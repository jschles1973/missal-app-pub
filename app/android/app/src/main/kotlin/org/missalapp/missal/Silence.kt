package org.missalapp.missal

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.text.DateFormat
import java.util.Calendar

// Auto-silence (R8, design §8.1): modes, snapshot and schedule; see lib/platform/README.md.
object Silence {
    private const val PREFS = "missal_silence"
    private const val KEY_MODE = "mode"
    private const val KEY_RULES = "rules"
    private const val KEY_SNAPSHOT = "snapshot"
    private const val CHANNEL = "silence"
    const val ACTION_TICK = "org.missalapp.missal.SILENCE_TICK"

    /** The volumes saved and muted (R8.3). */
    private val STREAMS = mapOf(
        "ring" to AudioManager.STREAM_RING,
        "notification" to AudioManager.STREAM_NOTIFICATION,
        "media" to AudioManager.STREAM_MUSIC,
        "alarm" to AudioManager.STREAM_ALARM,
        "system" to AudioManager.STREAM_SYSTEM,
    )

    private fun nm(ctx: Context) =
        ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun am(ctx: Context) = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Whether the user gave the app Do Not Disturb access (R8.12). */
    fun hasAccess(ctx: Context): Boolean = nm(ctx).isNotificationPolicyAccessGranted

    /** Whether exact alarms may be set (Android 12 and later ask the user). */
    fun canAlarm(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < 31) return true
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return am.canScheduleExactAlarms()
    }

    /** Whether notifications may be shown (Android 13 and later ask the user). */
    fun canNotify(ctx: Context): Boolean = nm(ctx).areNotificationsEnabled()

    /** Whether the silencer is on: a snapshot is waiting to be put back. */
    fun isSilenced(ctx: Context): Boolean = prefs(ctx).contains(KEY_SNAPSHOT)

    fun mode(ctx: Context): String = prefs(ctx).getString(KEY_MODE, "off") ?: "off"

    /** Sets the mode and acts on it at once (R8.5). */
    fun setMode(ctx: Context, mode: String): Boolean {
        prefs(ctx).edit().putString(KEY_MODE, mode).apply()
        return apply(ctx)
    }

    /** Saves the schedule's times; acts on them if the mode is Scheduled. */
    fun setRules(ctx: Context, json: String) {
        prefs(ctx).edit().putString(KEY_RULES, json).apply()
        apply(ctx)
    }

    /** Puts the phone in step with the mode. False if silencing wasn't allowed. */
    private fun apply(ctx: Context): Boolean = when (mode(ctx)) {
        "on" -> { arm(ctx, emptyList(), Calendar.getInstance()); silence(ctx) }
        "scheduled" -> { tick(ctx); !isSilenced(ctx) || hasAccess(ctx) }
        else -> { arm(ctx, emptyList(), Calendar.getInstance()); restore(ctx); true }
    }

    // Snapshots the sound settings, then mutes everything (R8.3); keeps the first snapshot (R8.4).
    fun silence(ctx: Context): Boolean {
        if (!hasAccess(ctx)) return false
        val p = prefs(ctx)
        if (p.contains(KEY_SNAPSHOT)) return true
        val a = am(ctx)
        val n = nm(ctx)
        val snap = JSONObject()
        snap.put("filter", n.currentInterruptionFilter)
        snap.put("ringer", a.ringerMode)
        for ((name, stream) in STREAMS) snap.put(name, a.getStreamVolume(stream))
        // Saved before anything changes, so a failure part way can still be undone.
        p.edit().putString(KEY_SNAPSHOT, snap.toString()).commit()
        // Volumes before and after silent mode: phones differ in which order they allow (Jason).
        muteVolumes(a)
        safely { a.ringerMode = AudioManager.RINGER_MODE_SILENT }
        safely { n.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_NONE) }
        muteVolumes(a)
        safely { a.ringerMode = AudioManager.RINGER_MODE_SILENT }
        return true
    }

    /** Writes the snapshot back and deletes it (R8.4). */
    fun restore(ctx: Context): Boolean {
        val p = prefs(ctx)
        val json = p.getString(KEY_SNAPSHOT, null) ?: return true
        // Without permission nothing can be put back, so keep the snapshot for later (R8.17, R8.18).
        if (!hasAccess(ctx)) return false
        val snap = try { JSONObject(json) } catch (e: Exception) { null }
        if (snap != null) {
            val a = am(ctx)
            // Do Not Disturb first: while it is on, Android refuses some volume changes.
            safely { nm(ctx).setInterruptionFilter(snap.getInt("filter")) }
            for ((_, stream) in STREAMS) {
                safely { a.adjustStreamVolume(stream, AudioManager.ADJUST_UNMUTE, 0) }
            }
            safely { a.ringerMode = snap.getInt("ringer") }
            for ((name, stream) in STREAMS) {
                if (snap.has(name)) safely { a.setStreamVolume(stream, snap.getInt(name), 0) }
            }
            // Once more: some phones only take the ringer mode after the volumes.
            safely { a.ringerMode = snap.getInt("ringer") }
        }
        p.edit().remove(KEY_SNAPSHOT).apply()
        return true
    }

    private fun muteVolumes(a: AudioManager) {
        for ((_, stream) in STREAMS) {
            safely { a.adjustStreamVolume(stream, AudioManager.ADJUST_MUTE, 0) }
            safely { a.setStreamVolume(stream, minVolume(a, stream), 0) }
        }
    }

    private fun minVolume(a: AudioManager, stream: Int): Int =
        if (Build.VERSION.SDK_INT >= 28) a.getStreamMinVolume(stream) else 0

    private inline fun safely(f: () -> Unit) {
        try { f() } catch (e: Exception) { /* a phone that refuses one setting keeps the rest */ }
    }

    // Scheduled mode: silence or restore now, notify, then arm the next alarm (R8.13).
    fun tick(ctx: Context, notify: Boolean = true) {
        val now = Calendar.getInstance()
        if (mode(ctx) != "scheduled") {
            arm(ctx, emptyList(), now)
            return
        }
        val rules = rules(ctx)
        // No permission: force Off and say so; the app shows why when opened (R8.17).
        if (!hasAccess(ctx)) {
            prefs(ctx).edit().putString(KEY_MODE, "off").apply()
            arm(ctx, emptyList(), now)
            if (notify) post(ctx, "Mute forced off", "Missal can no longer mute your phone. Open Missal to allow it.")
            return
        }
        val win = windows(rules, now).firstOrNull { (s, e) -> now.timeInMillis >= s && now.timeInMillis < e }
        if (win != null && !isSilenced(ctx)) {
            if (silence(ctx) && notify) notifyStart(ctx, win.second)
        } else if (win == null && isSilenced(ctx)) {
            if (restore(ctx) && notify) notifyEnd(ctx)
        }
        arm(ctx, rules, now)
    }

    private data class Rule(val days: Set<Int>, val start: Int, val end: Int)

    private fun rules(ctx: Context): List<Rule> {
        val json = prefs(ctx).getString(KEY_RULES, null) ?: return emptyList()
        val out = mutableListOf<Rule>()
        try {
            val a = JSONArray(json)
            for (i in 0 until a.length()) {
                val o = a.getJSONObject(i)
                val d = o.getJSONArray("days")
                val days = (0 until d.length()).map { d.getInt(it) }.toSet()
                out.add(Rule(days, minutes(o.getString("start")), minutes(o.getString("end"))))
            }
        } catch (e: Exception) {
            return emptyList()
        }
        return out
    }

    private fun minutes(hhmm: String): Int {
        val (h, m) = hhmm.split(":").map { it.toInt() }
        return h * 60 + m
    }

    /** Each time's windows that start from 8 days ago to 8 days ahead, as [start, end) millis. */
    private fun windows(rules: List<Rule>, now: Calendar): List<Pair<Long, Long>> {
        val out = mutableListOf<Pair<Long, Long>>()
        for (offset in -8..8) {
            val day = (now.clone() as Calendar).apply {
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                add(Calendar.DAY_OF_MONTH, offset)
            }
            val weekday = day.get(Calendar.DAY_OF_WEEK) - 1 // 0 = Sunday
            for (r in rules) {
                if (weekday !in r.days) continue
                val s = (day.clone() as Calendar).apply { add(Calendar.MINUTE, r.start) }
                val e = (day.clone() as Calendar).apply {
                    add(Calendar.MINUTE, if (r.end > r.start) r.end else r.end + 24 * 60)
                }
                out.add(Pair(s.timeInMillis, e.timeInMillis))
            }
        }
        return out
    }

    private fun pending(ctx: Context): PendingIntent {
        val i = Intent(ctx, SilenceReceiver::class.java).setAction(ACTION_TICK)
        return PendingIntent.getBroadcast(
            ctx, 0, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun arm(ctx: Context, rules: List<Rule>, now: Calendar) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = pending(ctx)
        am.cancel(pi)
        if (rules.isEmpty()) return
        val t = now.timeInMillis
        val next = windows(rules, now)
            .flatMap { listOf(it.first, it.second) }
            .filter { it > t }
            .minOrNull() ?: return
        if (canAlarm(ctx)) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        } else {
            // Without exact alarms Android may run this a few minutes late.
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        }
    }

    // Notifications at each scheduled start and end (R8.11).

    private fun notifyStart(ctx: Context, until: Long) {
        val time = DateFormat.getTimeInstance(DateFormat.SHORT).format(until)
        post(ctx, "Missal silenced your phone until $time", "Scheduled auto-silence has begun.")
    }

    private fun notifyEnd(ctx: Context) {
        post(ctx, "Missal turned your sound back on", "Scheduled auto-silence has ended.")
    }

    /** The launcher icon (chalice and host) as a picture, for the notice. */
    private fun appIcon(ctx: Context): android.graphics.Bitmap? = try {
        val d = ctx.packageManager.getApplicationIcon(ctx.packageName)
        val size = (64 * ctx.resources.displayMetrics.density).toInt()
        val bmp = android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
        val c = android.graphics.Canvas(bmp)
        d.setBounds(0, 0, size, size)
        d.draw(c)
        bmp
    } catch (e: Exception) { null }

    private fun post(ctx: Context, title: String, text: String) {
        if (!canNotify(ctx)) return
        val n = nm(ctx)
        if (Build.VERSION.SDK_INT >= 26 && n.getNotificationChannel(CHANNEL) == null) {
            n.createNotificationChannel(
                NotificationChannel(CHANNEL, "Auto-silence", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "When a scheduled auto-silence begins and ends"
                    setSound(null, null) // never make a sound about silence
                })
        }
        val open = PendingIntent.getActivity(
            ctx, 1, Intent(ctx, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= 26) android.app.Notification.Builder(ctx, CHANNEL)
        else android.app.Notification.Builder(ctx)
        val notification = b
            .setSmallIcon(R.drawable.ic_stat_missal)
            // The app's own icon beside the text, as other apps show theirs (Jason).
            .also { nb -> appIcon(ctx)?.let { nb.setLargeIcon(it) } }
            .setColor(0xFF1F3A5F.toInt())
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        safely { n.notify(7, notification) }
    }
}

/** The schedule's alarm, and the events after which alarms must be armed again (R8.6). */
class SilenceReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // The receiver is exported for the system's events, so any other broadcast is ignored.
        if (intent.action !in ACTIONS) return
        // Every scheduled start and end gets a notice, whatever brought it about (Jason).
        Silence.tick(context)
    }

    companion object {
        /** Our alarm plus the manifest's intent-filter actions; test/silence_receiver_test.dart keeps them alike. */
        val ACTIONS = setOf(
            Silence.ACTION_TICK,
            "android.intent.action.BOOT_COMPLETED",
            "android.intent.action.TIME_SET",
            "android.intent.action.TIMEZONE_CHANGED",
            "android.intent.action.MY_PACKAGE_REPLACED",
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED",
        )
    }
}
