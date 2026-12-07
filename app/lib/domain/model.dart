// The content model (design §3.1): what a Mass is made of, independent of
// how it is stored or drawn. Pure Dart, no Flutter imports.

/// How a line is said (R3.6, R10.4).
enum Voice { aloud, silent, sung }

/// What the congregation does (R5.2).
enum Posture { stand, sit, kneel, walk }

Voice parseVoice(String? s) => switch (s) {
  'silent' => Voice.silent,
  'sung' => Voice.sung,
  _ => Voice.aloud,
};

Posture? parsePosture(String? s) => switch (s?.toLowerCase()) {
  'stand' => Posture.stand,
  'sit' => Posture.sit,
  'kneel' => Posture.kneel,
  'walk' => Posture.walk,
  _ => null,
};

/// One row of a Mass, with a stable [id] (R4.7) and a [source] (R11.1).
sealed class Item {
  const Item({required this.id, required this.source, this.pos, this.up});

  final String id;
  final String source;

  /// Diagram position, when this item changes it (R5.3).
  final String? pos;

  /// Your posture, when this item changes it (R5.3).
  final Posture? up;
}

/// Words said or sung, with Latin and English.
class Line extends Item {
  const Line({
    required super.id,
    required super.source,
    required this.who,
    required this.voice,
    required this.la,
    required this.en,
    this.consecration = false,
    super.pos,
    super.up,
  });

  /// Speaker letter: P, S, ℟, Ch, L, D, Sd.
  final String who;
  final Voice voice;
  final String la;
  final String en;

  /// Words of Consecration.
  final bool consecration;
}

/// An instruction in red.
class Rubric extends Item {
  const Rubric({
    required super.id,
    required super.source,
    required this.en,
    this.brief,
    super.pos,
    super.up,
  });
  final String en;

  /// The short form for brief mode: null = [en], '' = left out (Jason).
  final String? brief;

  /// What brief mode shows; null when it leaves this rubric out.
  String? shown(bool short) => !short || brief == null
      ? en
      : brief!.isEmpty
      ? null
      : brief;
}

/// A citation or small heading, such as "Isaiah 61:10".
class Cite extends Item {
  const Cite({
    required super.id,
    required super.source,
    required this.en,
    super.pos,
    super.up,
  });
  final String en;
}

/// A moment when a bell customarily rings (R3.9).
class Bell extends Item {
  const Bell({
    required super.id,
    required super.source,
    required this.label,
    required this.rings,
  });

  /// Short label, such as "Elevation of the Host".
  final String label;

  /// 1 or 3.
  final int rings;
}

/// A choice the parish makes (R3.13): one labeled list of items per alternative.
class Choice extends Item {
  const Choice({
    required super.id,
    required super.source,
    required this.group,
    required this.label,
    required this.options,
    this.initial,
    this.follows = false,
  });

  /// What a pick is remembered by.
  final String group;

  /// Shown before the options, e.g. 'Gospel'.
  final String label;
  final List<ChoiceOption> options;

  /// The key of the option shown before any pick (else the first).
  final String? initial;

  /// Follows an earlier choice of the same [group] and shows no chips of its own.
  final bool follows;
}

class ChoiceOption {
  const ChoiceOption({
    required this.key,
    required this.label,
    required this.items,
    this.missing = false,
    this.when,
    this.replaces = false,
  });

  final String key;
  final String label;
  final List<Item> items;

  /// The day rule (content/rules/of_days.yaml) that offers this option; null = every day.
  final String? when;

  /// On a day [when] matches, this option is the only kind offered (the others go).
  final bool replaces;

  /// The option's text is not in the app yet (only its citation).
  final bool missing;
}

/// A layout mark (R3.24): a small heading, OPTIONAL before the next box, or a hymn box's start and end.
class Mark extends Item {
  const Mark({
    required super.id,
    required super.source,
    required this.kind,
    this.text = '',
  });

  /// 'head', 'optional', 'music' or 'end'.
  final String kind;

  /// A heading's words.
  final String text;
}

/// A named part of the Mass, such as the Kyrie or the Canon.
class Section {
  const Section({
    required this.name,
    required this.la,
    required this.rite,
    required this.posture,
    required this.pos,
    required this.items,
  });

  final String name;
  final String la;
  final String rite;
  final Posture posture;
  final String pos;
  final List<Item> items;
}

/// One Mass, ready to show: every section in order (R3.1).
class Mass {
  const Mass({
    required this.id,
    required this.celebrationId,
    required this.form,
    required this.kind,
    required this.rankLine,
    required this.sections,
  });

  final String id;
  final String celebrationId;

  /// 'TLM' or 'OF'.
  final String form;

  /// 'low', 'high', 'solemn' for the Latin Mass; 'of' for the modern Mass.
  final String kind;
  final String rankLine;
  final List<Section> sections;

  Iterable<Item> get items => sections.expand((s) => s.items);
}

/// A celebration's Propers for some seasons (task 1.4), or readings for some cycles (1.6a).
class ProperVariant {
  const ProperVariant({
    required this.seasons,
    required this.preface,
    required this.rankLine,
    required this.slots,
  });

  /// Divinum Officium season names, e.g. 'Adventus'; for modern readings the cycles.
  final List<String> seasons;

  /// Which preface: a section name of the Prefaces, e.g. 'Communis', 'Nat'.
  final String preface;
  final String rankLine;

  /// Slot name (introitus, collect, lectio, ...) to its items, in Mass order.
  final Map<String, List<Item>> slots;
}

/// A prayer in the Library (task 1.7; R7.4, R7.5).
class Prayer {
  const Prayer({
    required this.id,
    required this.group,
    required this.en,
    required this.la,
    required this.note,
    required this.source,
    required this.checked,
    required this.lines,
  });

  final String id;

  /// Shelf group, e.g. 'Basic prayers', 'Prayers to Mary'.
  final String group;

  /// English and Latin titles; [la] is null when there is no traditional Latin text.
  final String en;
  final String? la;
  final String? note;

  /// Where the text comes from (R7.5).
  final String source;

  /// True once the text has been compared with a printed edition.
  final bool checked;

  /// [Line.who] is '℣', '℟' or empty; [Line.la] is empty when there is no Latin.
  final List<Line> lines;
}

/// What is celebrated on one date in one form (task 2.1).
class CalendarDay {
  const CalendarDay({
    required this.date,
    required this.form,
    required this.celebrationId,
    required this.titleLa,
    required this.titleEn,
    required this.rank,
    required this.color,
    required this.season,
    required this.commemorationId,
    this.options = const [],
    this.sundayCycle,
    this.weekdayCycle,
    this.holyDay,
    this.readingsId,
  });

  /// ISO date, e.g. '2025-12-08'.
  final String date;

  /// 'TLM' or 'OF'.
  final String form;

  /// The Mass of the day; with several Masses (Christmas, All Souls), the first, '.m1'.
  final String celebrationId;
  final String titleLa;
  final String titleEn;

  /// E.g. 'I class' (1962), or 'Solemnity', 'Feast', 'Memorial', 'Weekday' (modern).
  final String rank;

  /// Vestment color: white, red, green, violet, rose, black.
  final String color;
  final String season;

  /// A celebration commemorated in the Mass, if any.
  final String? commemorationId;

  /// Modern Mass: optional memorials instead of the weekday, as (ID, English title).
  final List<({String id, String titleEn})> options;

  /// Modern Mass: the Lectionary cycles, 'A'/'B'/'C' and 'I'/'II'.
  final String? sundayCycle;
  final String? weekdayCycle;

  /// US holy day: 'obligation', 'lifted' (this year), or null; Sundays are not flagged.
  final String? holyDay;

  bool get isHolyDayOfObligation => holyDay == 'obligation';

  /// The holy day line (R1.1), or null.
  String? get holyDayLine => switch (holyDay) {
    'obligation' => 'Holy Day of Obligation',
    'lifted' => 'Holy day (the obligation is lifted this year)',
    _ => null,
  };

  /// Modern Mass: the Lectionary cycle line, e.g. "Year A", "Year II" (task 4.4).
  String? get cycleLine {
    if (form != 'OF') return null;
    // The Easter Octave and All Souls read their own readings every year.
    if (rank == 'Octave of Easter' || rank == 'Commemoration') return null;
    const festive = {'Sunday', 'Solemnity', 'Feast', 'Triduum'};
    final c = festive.contains(rank) ? sundayCycle : weekdayCycle;
    return c == null || c.isEmpty ? null : 'Year $c';
  }

  /// Modern Mass: whose readings are read (a memorial's weekday); see ContentPack.readings.
  final String? readingsId;
}
