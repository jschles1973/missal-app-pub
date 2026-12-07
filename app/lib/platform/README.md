# Platform layer

Android services: auto-silence (Do Not Disturb, alarms), keep-screen-on (design §8), and the app version from the phone (`app_version.dart`).

## Auto-silence (`silence.dart`, `android/.../Silence.kt`)

The work is done in Kotlin, which keeps the mode, so silence and the schedule hold with the app
closed and after a restart (R8, design §8.1).

- **Modes:** "off", "on" and "scheduled". Setting one acts at once (R8.5): On silences the phone,
  Off puts its sound settings back, Scheduled follows the times.
- **Silencing (R8.3, R8.4):** done once: a snapshot of every sound setting is saved, then
  everything is muted, alarms included, and the phone is not watched afterward. If already
  silenced, the first snapshot is kept. Turning off writes the snapshot back and deletes it.
  Volumes are muted before and again after silent mode, because phones differ in which order
  they allow (Jason's test: the ringer stayed on).
- **Times (R8.2):** days of the week (0 = Sunday) and a start and end, "HH:mm", sent as JSON. An
  end at or before the start runs into the next day, and Saturday night runs into Sunday. Two
  times overlap when they share any minute of the week; overlapping times are shown as one
  stretch, from the earliest start to the latest end.
- **Schedule (R8.13):** one alarm is armed at a time, for the next start or end. When it fires,
  the phone is silenced if a time is running and restored if none is, then the next alarm is
  armed. A missed or late alarm (phone off, restart, time change) is put right at the next tick,
  and the phone is never left silent past an end time. Each start and end posts a notice; the
  start's comes only after everything is muted, and its channel has no sound (R8.11).
- **Permissions:** exact alarms (Android 12 and later) or the schedule may run a few minutes
  late; notifications (Android 13 and later) for the start and end notices.

## Speech (`speech.dart`)

The phone's own text-to-speech for the prayers' Play buttons (R7.7, R20.1, R20.2), through the
`flutter_tts` plugin: one sentence at a time, in a locale, with a pitch and pace; whether a
language's voice data is on the phone; and `openSpeechSettings` on `missal/platform` to download
one (R20.3). The manifest's TTS_SERVICE query lets Android 11 and later find the speech engine.
English uses Google's engine and a voice picked by its exact name; `hasVoice` checks that voice is
installed and needs no network (R7.10).
Linux and tests have no phone voices, so `StandInSpeech` records each sentence and waits about as
long as speaking it would.

