// The rosary screen's words: what the voice says at each step and what the title box and prayer box show. R23.
part of 'rosary_screen.dart';

extension _RosaryTexts on _RosaryScreenState {
  /// This step's English for the voice (℣ parts only when you respond); announcements reveal the title (B11).
  void _read({Duration wait = Duration.zero}) {
    final m = mysteries;
    final List<SpokenPart> parts;
    final show = _show;
    if (step.prayer != null) {
      final mk = marks?[step.prayer] as Map<String, dynamic>?;
      final lines = [
        for (final l in _lines()) lineSplit(l.who, l.la, l.en, mk),
      ];
      final leadOnly =
          sound.mode == ReadMode.lead &&
          mk?['whole'] != true; // Fatima Prayer: always whole (B06)
      final say = spokenText(lines, leadOnly: leadOnly);
      final why = step.intention; // the opening Aves' intentions, aloud when switched on (Jason 2026-12-17)
      parts = [
        if (why != null && sound.intentions) ('For an increase in $why.', null),
        (say, null),
      ];
    } else if (step.title == TitleKind.mystery && m != null) {
      // the group stays; the name and picture, the verse, then the fruit appear as each is read (B11)
      final x = m.mystery(group, step.mystery);
      parts = [
        ('The ${ordinal(step.mystery)} Mystery: ${x.name}.', () => show(2)),
        (x.verse, () => show(3)),
        ('The fruit of the mystery: ${x.fruit}.', () => show(4)),
      ];
    } else if (step.title == TitleKind.opening &&
        step.prayer == null &&
        m != null) {
      // the card appears at once, empty; the group fades in as read, then "Opening prayers" with its verse (B04a)
      show(0);
      parts = [
        ('${m.title(group)}.', () => show(1)),
        (m.openingVerse, () => show(4)),
      ];
    } else {
      parts = const [];
    }
    if (at == steps.length - 1) reader.on = false;
    // after an announcement the user moves on (Jason 21:25: pause for the user to advance)
    final stay =
        step.mode == RosaryMode.stage && step.title == TitleKind.mystery;
    reader.read(parts, stay ? () {} : () => _go(1, auto: true), wait: wait);
  }

  TitleInfo? _title() {
    final m = mysteries;
    if (m == null || step.title == TitleKind.none) return null;
    final g = m.title(group);
    return switch (step.title) {
      TitleKind.opening => TitleInfo(
        group: g,
        name: 'Opening prayers',
        ref: m.openingRef,
        verse: m.openingVerse,
      ),
      TitleKind.closing => TitleInfo(group: g, name: 'Closing prayers'),
      _ => () {
        final x = m.mystery(group, step.mystery);
        return TitleInfo(
          group: g,
          name: 'The ${ordinal(step.mystery)} Mystery: ${x.name}',
          ref: x.ref,
          fruit: x.fruit,
          verse: x.verse,
          picture: x.picture,
        );
      }(),
    };
  }

  List<Line> _lines() {
    final p = widget.prayers.where((p) => p.id == step.prayer).firstOrNull;
    if (p == null) return const [];
    final ls = step.lines;
    return ls == null
        ? p.lines
        : [
            for (final i in ls)
              if (i < p.lines.length) p.lines[i],
          ];
  }

  Widget _prayer(bool pray) => Align(
    alignment: Alignment.topLeft,
    child: FractionallySizedBox(
      widthFactor: 0.6,
      child: Measure(
        onHeight: _boxHeight,
        child: AnimatedOpacity(
          opacity: pray ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          child: pray
              ? ValueListenableBuilder(
                  valueListenable: reader.word,
                  builder: (_, w, _) {
                    final mk = marks?[step.prayer] as Map<String, dynamic>?;
                    // the prayer is the last part read; the intention, when said, comes first (Jason 2026-12-17)
                    final part = step.intention != null && sound.intentions
                        ? 1
                        : 0;
                    return PrayerBox(
                      label: step.label,
                      lines: _lines(),
                      settings: widget.settings,
                      marks: mk,
                      onNext: reader.autoAdvance ? null : () => _go(1),
                      seeThrough: sound.art == MysteryArt.page,
                      said: sound.highlight && w != null && w.part == part
                          ? (start: w.start, end: w.end)
                          : null,
                      leadOnly:
                          sound.mode == ReadMode.lead && mk?['whole'] != true,
                    );
                  },
                )
              : const SizedBox(),
        ),
      ),
    ),
  );
}
