# State layer

App state and settings as Riverpod providers (design §2, §8.3).

## Prayer reader (`prayer_reader.dart`)

Reads a Library prayer aloud (R7.7): the English or Latin lines joined and cut into sentences at
full stops, colons, semicolons, question and exclamation marks, then spoken in turn. Latin is
respelled for the chosen voice's language (`domain/latin_respelling.dart`) and spoken with its
pitch and speed (`domain/latin_voices.dart`). A second tap, the other button, or leaving the
prayer stops it at once.
