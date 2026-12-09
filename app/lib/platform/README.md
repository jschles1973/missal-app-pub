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

The phone's own text-to-speech for the English prayers (R7.10), through the `flutter_tts`
plugin: one sentence at a time, with Google's engine and a voice picked by its exact name;
`hasVoice` checks that voice is installed and needs no network, and `openSpeechSettings` on
`missal/platform` opens the phone's speech settings. The manifest's TTS_SERVICE query lets
Android 11 and later find the speech engine. Linux and tests have no phone voices, so
`StandInSpeech` records each sentence and waits about as long as speaking it would.

## Latin voices (`voice_engine.dart`, `voice_files.dart`, `sound_player.dart`)

The app's own Latin voices (R20, design §7.5). `VoiceEngine` runs sherpa-onnx 2.0.3 on its own
long-lived isolate, keeping Kokoro and the last Piper voice loaded, and returns each sentence as
samples. Piper's noise is set to 1e-9, not 0, because the engine reads 0 as "use the default".
The engine needs real file paths: `CopiedVoiceFiles` copies the voice files out of the APK on
first use into the app's support folder, and again only when the build changes (Build 10,
Jason's option A; task 20.7 moves to one copy before release). `FolderVoiceFiles` reads the
folder `make voices` writes, for tests and the Beelink. `SoundPlayer` plays a finished WAV from
memory with the `audioplayers` plugin.

