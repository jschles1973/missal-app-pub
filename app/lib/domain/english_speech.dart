// How the phone's English voice reads a prayer: which named voice, the pauses the app adds,
// and words respelled so the voice says them as chosen (R7.7, R7.10; english_speech.json).

/// One of Google's offline English voices, by its exact name.
class EnglishVoice {
  const EnglishVoice(this.id, this.label, this.name);
  final String id, label, name;
}

/// One piece the voice speaks, and the silence the app adds after it.
class SpokenPiece {
  const SpokenPiece(this.text, this.pause);
  final String text;
  final Duration pause;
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
  List<SpokenPiece> pieces(Iterable<String> lines) {
    final out = <SpokenPiece>[];
    for (final line in lines.where((l) => l.trim().isNotEmpty)) {
      final parts = _sentences(line);
      for (var i = 0; i < parts.length; i++) {
        final last = i == parts.length - 1;
        if (_amen.hasMatch(parts[i]) && out.isNotEmpty) {
          // A lone Amen is said too high; it joins the sentence before (Jason, 2026-12-05).
          final prev = out.removeLast();
          out.add(
            SpokenPiece('${prev.text} ${parts[i]}', last ? _line : _sentence),
          );
        } else {
          out.add(SpokenPiece(respell(parts[i]), last ? _line : _sentence));
        }
      }
    }
    if (out.isEmpty) return out;
    out.add(SpokenPiece(out.removeLast().text, Duration.zero));
    return out;
  }
}

final _word = RegExp(r"[A-Za-z’']+");
final _amen = RegExp(r'^amen[.!]?$', caseSensitive: false);

// Sentence ends only: a cut at a comma, colon or semicolon makes the voice fall early.
List<String> _sentences(String text) => [
  for (final m in RegExp(r'[^.?!]+[.?!]*').allMatches(text))
    if (m.group(0)!.trim().isNotEmpty) m.group(0)!.trim(),
];
