// How the phone's English voice reads a prayer: which named voice, the pauses the app adds,
// and words respelled so the voice says them as chosen (R7.7, R7.10; english_speech.json).

import 'spoken_pieces.dart';

export 'spoken_pieces.dart' show SpokenPiece, SpokenLine;

/// One of Google's offline English voices, by its exact name.
class EnglishVoice {
  const EnglishVoice(this.id, this.label, this.name);
  final String id, label, name;
}

/// The settings of english_speech.json, ready to use.
class EnglishSpeech {
  EnglishSpeech._(
    this.locale,
    this.voices,
    this._sentence,
    this._line,
    this._words,
  );

  /// Reads the decoded english_speech.json.
  factory EnglishSpeech.fromJson(Map<String, dynamic> json) {
    final pauses = json['pauses_ms'] as Map<String, dynamic>;
    return EnglishSpeech._(
      json['locale'] as String,
      [
        for (final v in json['voices'] as List<dynamic>)
          EnglishVoice(
            v['id'] as String,
            v['label'] as String,
            v['name'] as String,
          ),
      ],
      Duration(milliseconds: pauses['sentence'] as int),
      Duration(milliseconds: pauses['line'] as int),
      {
        for (final e in ((json['words'] ?? {}) as Map<String, dynamic>).entries)
          e.key: e.value as String,
      },
    );
  }

  final String locale;
  final List<EnglishVoice> voices;
  final Duration _sentence, _line;
  final Map<String, String> _words;

  /// The voice with [id], or the first one, the default.
  EnglishVoice voice(String? id) =>
      voices.firstWhere((v) => v.id == id, orElse: () => voices.first);

  /// [text] with each listed word respelled, keeping its capital and punctuation.
  String respell(String text) => text.replaceAllMapped(_word, (m) {
    final w = m.group(0)!, spoken = _words[w.toLowerCase()];
    if (spoken == null) return w;
    return w[0] == w[0].toLowerCase()
        ? spoken
        : spoken[0].toUpperCase() + spoken.substring(1);
  });

  /// The prayer's [lines] cut at sentence ends, each with its pause; nothing after the last.
  List<SpokenPiece> pieces(Iterable<String> lines) =>
      linePieces([for (final l in lines) (text: l, response: false)]);

  /// As [pieces], keeping which lines the response voice reads (R7.9).
  List<SpokenPiece> linePieces(Iterable<SpokenLine> lines) =>
      spokenPieces(lines, sentence: _sentence, line: _line, respell: respell);
}

final _word = RegExp(r"[A-Za-z’']+");
