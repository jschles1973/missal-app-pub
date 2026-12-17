// What the voice says vs what the screen shows (Jason 2026-12-17): speech-only respellings ("us, sinners") change
// the text's length, so each spoken position keeps a link back to the shown text for the word highlight. R23.

/// [text] as spoken, and for each spoken position (plus the end) its position in the shown text.
typedef SpokenMap = ({String text, List<int> back});

/// Applies [respell] (shown -> spoken) in its order, keeping the link back to [shown].
SpokenMap respellMapped(String shown, Map<String, String> respell) {
  var text = shown;
  var back = [for (var i = 0; i <= shown.length; i++) i];
  respell.forEach((from, to) {
    if (from.isEmpty) return;
    // the unchanged start and end of the phrase map letter for letter; the changed middle maps to where it was
    var pre = 0, suf = 0;
    while (pre < from.length && pre < to.length && from[pre] == to[pre]) {
      pre++;
    }
    while (suf < from.length - pre &&
        suf < to.length - pre &&
        from[from.length - 1 - suf] == to[to.length - 1 - suf]) {
      suf++;
    }
    final out = StringBuffer(), map = <int>[];
    var i = 0;
    while (true) {
      final j = text.indexOf(from, i);
      if (j < 0) break;
      out.write(text.substring(i, j));
      map.addAll(back.sublist(i, j));
      out.write(to);
      for (var k = 0; k < to.length; k++) {
        final o = k < pre
            ? k
            : k >= to.length - suf
            ? from.length - (to.length - k)
            : pre.clamp(0, from.length - 1);
        map.add(back[j + o]);
      }
      i = j + from.length;
    }
    out.write(text.substring(i));
    map.addAll(back.sublist(i));
    text = out.toString();
    back = map;
  });
  return (text: text, back: back);
}

/// Which of [pieces] (joined by one space) holds spoken range [start, end), and the range inside it; null between.
({int piece, int start, int end})? pieceOf(
  List<String> pieces,
  int start,
  int end,
) {
  var at = 0;
  for (var i = 0; i < pieces.length; i++) {
    final p = pieces[i];
    if (start >= at && start < at + p.length) {
      return (
        piece: i,
        start: start - at,
        end: (end - at).clamp(start - at, p.length),
      );
    }
    at += p.length + 1;
  }
  return null;
}
