package org.missalapp.missal

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.ryanheise.audioservice.AudioService
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity: the rosary's media notification shares this engine (R23, Build 15).
class MainActivity : AudioServiceActivity() {
    // Closed by the user (swiped away): end the media service and the app's Dart side, so nothing keeps running.
    override fun onDestroy() {
        super.onDestroy()
        if (!isFinishing) return
        stopService(Intent(this, AudioService::class.java))
        AudioServicePlugin.disposeFlutterEngine()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "missal/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Opens the phone's email app with a message ready to send (task 3.9).
                    "sendEmail" -> {
                        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")).apply {
                            putExtra(Intent.EXTRA_EMAIL, arrayOf(call.argument<String>("to")))
                            putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("subject"))
                            putExtra(Intent.EXTRA_TEXT, call.argument<String>("body"))
                        }
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (e: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    // The build number CI gives the APK (its run number).
                    "build" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        val code = if (Build.VERSION.SDK_INT >= 28) info.longVersionCode
                                   else @Suppress("DEPRECATION") info.versionCode.toLong()
                        result.success(code.toString())
                    }
                    // Leaving the app pauses the rosary; a locked screen does not (R23.9, Build 26).
                    "screenOn" -> result.success((getSystemService(POWER_SERVICE) as PowerManager).isInteractive)
                    else -> result.notImplemented()
                }
            }
        // Auto-silence (R8, task 8.1): see Silence.kt.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "missal/silence")
            .setMethodCallHandler { call, result ->
                val ctx = applicationContext
                when (call.method) {
                    "status" -> result.success(mapOf(
                        "access" to Silence.hasAccess(ctx),
                        "exactAlarms" to Silence.canAlarm(ctx),
                        "notifications" to Silence.canNotify(ctx),
                        "silenced" to Silence.isSilenced(ctx),
                        "mode" to Silence.mode(ctx)))
                    "setMode" -> result.success(Silence.setMode(ctx, call.argument<String>("mode") ?: "off"))
                    "setRules" -> {
                        Silence.setRules(ctx, call.argument<String>("rules") ?: "[]")
                        result.success(true)
                    }
                    "askNotifications" -> result.success(askNotifications())
                    "openAccess" -> result.success(open(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)))
                    "openAlarms" -> result.success(
                        Build.VERSION.SDK_INT >= 31 && open(Intent(
                            Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                            Uri.parse("package:$packageName"))))
                    else -> result.notImplemented()
                }
            }
    }

    // Asks once for notifications (Android 13+); after that opens the app's notification settings.
    private fun askNotifications(): Boolean {
        val prefs = getSharedPreferences("missal_silence", MODE_PRIVATE)
        if (Build.VERSION.SDK_INT >= 33 && !prefs.getBoolean("askedNotifications", false)) {
            prefs.edit().putBoolean("askedNotifications", true).apply()
            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 7)
            return true
        }
        return open(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
    }

    private fun open(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    }
}
