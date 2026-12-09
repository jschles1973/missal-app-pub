# State layer

App state and settings as Riverpod providers (design §2, §8.3).

## Prayer reader (`prayer_reader.dart`)

Reads a Library prayer aloud (R7.7–R7.10): each line cut into sentences at full stops, question
and exclamation marks only, with the pauses of the data between them. With Two voices the ℟
lines go to the response voice (R7.9). It makes the next sentence while one plays and answers
the six deck buttons; Stop keeps the place, and leaving the prayer stops it. English goes to the
phone's voices (`platform/speech.dart`); Latin to `latin_speech.dart`.

## Latin speech (`latin_speech.dart`)

Loads the voice data and engine once for the whole app, makes a sentence in the chosen voice
with its speed and reverb (`domain/latin_voice.dart`, `domain/voice_effects.dart`), and keeps the
last 12 sentences made, so Rewind and a replay start at once.
