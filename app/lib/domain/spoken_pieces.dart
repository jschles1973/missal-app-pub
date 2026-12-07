// A prayer cut into the pieces a voice speaks, each with the app's silence after it
// (R7.7, R7.9, R7.10). Shared by the English phone voices and the Latin voices.

/// One piece the voice speaks, the silence after it, and whether the response voice reads it.
class SpokenPiece {
  const SpokenPiece(this.text, this.pause, {this.response = false});
  final String text;
  final Duration pause;
  final bool response;
}

/// One line of a prayer to speak; [response] marks a ℟ line (R7.9).
typedef SpokenLine = ({String text, bool response});

/// The [lines] cut at sentence ends, each with its pause; nothing after the last.
List<SpokenPiece> spokenPieces(
  Iterable<SpokenLine> lines, {
  required Duration sentence,
  required Duration line,
  String Function(String)? respell,
}) {
  final out = <SpokenPiece>[];
  for (final l in lines.where((l) => l.text.trim().isNotEmpty)) {
    final parts = sentences(l.text);
    for (var i = 0; i < parts.length; i++) {
      final pause = i == parts.length - 1 ? line : sentence;
      final joins = out.isNotEmpty && out.last.response == l.response;
      if (_amen.hasMatch(parts[i]) && joins) {
        // A lone Amen is said too high; it joins the sentence before (Jason, 2026-12-05).
        final prev = out.removeLast();
        out.add(
          SpokenPiece('${prev.text} ${parts[i]}', pause, response: l.response),
        );
      } else {
        final text = respell == null ? parts[i] : respell(parts[i]);
        out.add(SpokenPiece(text, pause, response: l.response));
      }
    }
  }
  if (out.isEmpty) return out;
  final last = out.removeLast();
  out.add(SpokenPiece(last.text, Duration.zero, response: last.response));
  return out;
}

final _amen = RegExp(r'^amen[.!]?$', caseSensitive: false);

/// [text] cut at sentence ends only: a cut at a comma, colon or semicolon makes the voice fall early.
List<String> sentences(String text) => [
  for (final m in RegExp(r'[^.?!]+[.?!]*').allMatches(text))
    if (m.group(0)!.trim().isNotEmpty) m.group(0)!.trim(),
];
