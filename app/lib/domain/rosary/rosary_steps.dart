// The rosary's praying flow as a fixed list of steps (specs/rosary/requirements.md "Praying flow", nodes per section,
// Jason's closing rules 2026-12-16): which prayer, which view and node, Stage or Pray, what the title box shows. R23.
enum RosaryMode { stage, pray }

enum TitleKind { none, opening, mystery, closing }

enum MysteryGroup { joyful, luminous, sorrowful, glorious }

/// Mondays and Saturdays Joyful, Tuesdays and Fridays Sorrowful, Wednesdays and Sundays Glorious, Thursdays Luminous.
MysteryGroup groupFor(DateTime day) => switch (day.weekday) {
  DateTime.monday || DateTime.saturday => MysteryGroup.joyful,
  DateTime.tuesday || DateTime.friday => MysteryGroup.sorrowful,
  DateTime.thursday => MysteryGroup.luminous,
  _ => MysteryGroup.glorious,
};

class RosaryStep {
  const RosaryStep({
    required this.view,
    required this.node,
    required this.mode,
    this.title = TitleKind.none,
    this.mystery = 0,
    this.prayer,
    this.lines,
    this.label = '',
    this.anchor = 0.5,
    this.intention,
  });

  final int view; // 0 = opening, 1-5 = decade views
  final int node; // hand stop in the view, bottom to top; -1 = holder hand behind the crucifix
  final RosaryMode mode;
  final TitleKind title;
  final int mystery; // 1-5 for decade steps and announcements
  final String? prayer; // core pack prayer id
  final List<int>? lines; // which of its lines (null = all)
  final String label; // prayer box heading, e.g. 'Hail Mary ×3'
  final double
  anchor; // Stage: the rosary's centre at this fraction of the screen height
  final String? intention; // the three opening Aves: faith, hope, charity (said aloud when switched on)
}

const _ordinal = ['First', 'Second', 'Third', 'Fourth', 'Fifth'];
String ordinal(int n) => _ordinal[n - 1];

/// The optional closing prayers (Jason 2026-12-16), in their fixed order: core pack id and heading.
const optionalClosing = [
  ('memorare', 'Memorare'),
  ('michael', 'Prayer to St Michael'),
  ('gertrude', 'Prayer of St Gertrude'),
  ('requiem', 'Eternal Rest, for the faithful departed'),
];

/// The optional opening prayers (Jason 2026-12-17, option A), said after the Sign of the Cross in this order.
const optionalOpening = [
  ('contrition', 'Act of Contrition'),
  ('veni', 'Come, Holy Spirit'),
  ('pardon', 'Pardon Prayer (Fatima)'),
  ('morning', 'Morning Offering'),
];

/// The optional prayers a step list was built with, so a saved place stays on the same list (R23.16).
({List<String> opening, List<String> closing}) optionalIn(
  List<RosaryStep> steps,
) {
  final ids = {for (final s in steps) s.prayer};
  return (
    opening: [
      for (final (id, _) in optionalOpening)
        if (ids.contains(id)) id,
    ],
    closing: [
      for (final (id, _) in optionalClosing)
        if (ids.contains(id)) id,
    ],
  );
}

/// The whole rosary; [opening] and [optional] = the optional opening and closing prayers switched on (pack ids).
List<RosaryStep> rosarySteps({
  Set<String> opening = const {},
  Set<String> optional = const {},
}) {
  const medal = 7; // opening view nodes: crucifix, Our Father, 3 Aves, chain, Glory Be bead, medal
  final s = <RosaryStep>[
    const RosaryStep(view: 0, node: -1, mode: RosaryMode.stage),
    const RosaryStep(
      view: 0,
      node: -1,
      mode: RosaryMode.stage,
      title: TitleKind.opening,
    ),
    const RosaryStep(
      view: 0,
      node: -1,
      mode: RosaryMode.pray,
      title: TitleKind.opening,
      prayer: 'sign',
      label: 'Sign of the Cross',
    ),
    for (final (id, label) in optionalOpening)
      if (opening.contains(id))
        RosaryStep(
          view: 0,
          node: -1,
          mode: RosaryMode.pray,
          title: TitleKind.opening,
          prayer: id,
          label: label,
        ),
    const RosaryStep(
      view: 0,
      node: 0,
      mode: RosaryMode.pray,
      title: TitleKind.opening,
      prayer: 'credo',
      label: 'Apostles’ Creed',
    ),
    const RosaryStep(
      view: 0,
      node: 1,
      mode: RosaryMode.pray,
      title: TitleKind.opening,
      prayer: 'pater',
      label: 'Our Father',
    ),
    for (final (i, v) in const ['Faith', 'Hope', 'Charity'].indexed)
      RosaryStep(
        view: 0,
        node: 2 + i,
        mode: RosaryMode.pray,
        title: TitleKind.opening,
        prayer: 'ave',
        label: 'Hail Mary  ×${i + 1}  ·  for $v',
        intention: v.toLowerCase(),
      ),
    const RosaryStep(
      view: 0,
      node: 6, // the second Our Father bead; the first decade's Our Father is on the medal (Jason 2026-12-20)
      mode: RosaryMode.pray,
      title: TitleKind.opening,
      prayer: 'gloria',
      label: 'Glory Be',
    ),
  ];
  for (var d = 1; d <= 5; d++) {
    // announcement: Stage; decade 1 on the opening view at the medal, later ones on their own view at the bottom bead
    s.add(
      RosaryStep(
        view: d, // every announcement shows its decade's view, hand on its first node (Jason 21:25)
        node: 0,
        mode: RosaryMode.stage,
        title: TitleKind.mystery,
        mystery: d,
        anchor: 2 / 3,
      ),
    );
    s.add(
      RosaryStep(
        view: d,
        node: 0,
        mode: RosaryMode.pray,
        title: TitleKind.mystery,
        mystery: d,
        prayer: 'pater',
        label: 'Our Father',
      ),
    );
    for (var n = 1; n <= 10; n++) {
      s.add(
        RosaryStep(
          view: d,
          node: n,
          mode: RosaryMode.pray,
          title: TitleKind.mystery,
          mystery: d,
          prayer: 'ave',
          label: 'Hail Mary  ×$n',
        ),
      );
    }
    s.add(
      RosaryStep(
        view: d,
        node: 11,
        mode: RosaryMode.pray,
        title: TitleKind.mystery,
        mystery: d,
        prayer: 'gloria',
        label: 'Glory Be',
      ),
    );
    s.add(
      RosaryStep(
        view: d,
        node: 11,
        mode: RosaryMode.pray,
        title: TitleKind.mystery,
        mystery: d,
        prayer: 'fatima',
        label: 'Fatima Prayer',
      ),
    );
  }
  // closing (mandatory): Hail Holy Queen, its versicle, the Rosary Prayer, at the medal of the opening view
  s.addAll(const [
    RosaryStep(
      view: 0,
      node: medal,
      mode: RosaryMode.pray,
      title: TitleKind.closing,
      prayer: 'salve',
      lines: [0],
      label: 'Hail, Holy Queen',
    ),
    RosaryStep(
      view: 0,
      node: medal,
      mode: RosaryMode.pray,
      title: TitleKind.closing,
      prayer: 'salve',
      lines: [1, 2],
      label: 'Pray for us',
    ),
    RosaryStep(
      view: 0,
      node: medal,
      mode: RosaryMode.pray,
      title: TitleKind.closing,
      prayer: 'rosaryclose',
      label: 'Prayer after the Rosary',
    ),
  ]);
  for (final (id, label) in optionalClosing) {
    if (optional.contains(id)) {
      s.add(
        RosaryStep(
          view: 0,
          node: medal,
          mode: RosaryMode.pray,
          title: TitleKind.closing,
          prayer: id,
          label: label,
        ),
      );
    }
  }
  s.addAll(const [
    // end as it began (Jason 2026-12-17): the hand back on the crucifix for the Sign of the Cross
    RosaryStep(
      view: 0,
      node: -1,
      mode: RosaryMode.pray,
      title: TitleKind.closing,
      prayer: 'sign',
      label: 'Sign of the Cross',
    ),
    RosaryStep(
      view: 0,
      node: -1,
      mode: RosaryMode.stage,
      title: TitleKind.closing,
    ),
  ]);
  return s;
}
