// The modern Mass of a date (used by the assembler, assembler.dart): the
// Order of Mass, held in the Dec 8 Mass, with the day's own antiphons,
// prayers, Preface and readings in their places.
// Pure Dart, no Flutter imports.

import 'day_rules.dart';
import 'model.dart';
import 'sung_or_said.dart';

const _people = '℟';

Rubric _note(String id, String en, [String? brief]) =>
    Rubric(id: 'today.$id', source: 'missal-app', en: en, brief: brief);

const _gospelBooks = {
  'Mt': 'Matthew',
  'Mk': 'Mark',
  'Lk': 'Luke',
  'Jn': 'John',
};

/// Whether the Gloria is said (General Instruction of the Roman Missal 53).
bool hasGloria(CalendarDay d) =>
    d.rank == 'Solemnity' ||
    d.rank == 'Feast' ||
    d.rank == 'Octave of Easter' ||
    (d.rank == 'Sunday' && d.season != 'Advent' && d.season != 'Lent');

/// Whether the Creed is said (GIRM 68): Sundays and solemnities.
bool hasCreed(CalendarDay d) => d.rank == 'Sunday' || d.rank == 'Solemnity';

/// Today's modern Mass: [ordinary] with [day]'s readings; [licensed] wins slot by slot.
Mass todaysModernMass(
  Mass ordinary,
  CalendarDay day,
  ProperVariant? readings, {
  ProperVariant? licensed,
  List<ProperVariant> missal = const [],
  DayRules rules = const DayRules({}),
}) {
  if (day.celebrationId == ordinary.celebrationId) {
    return _forDay(ordinary, day, rules, ordinary.sections);
  }
  final slots = {...?readings?.slots, ...?licensed?.slots};
  final proper = missalOptions(missal, day);
  // Dec 8's own texts never reach another day; the Order of Mass is shared.
  final own = '${ordinary.celebrationId}.';
  final sections = <Section>[];
  for (final s in ordinary.sections) {
    final items = _section(
      s,
      day,
      slots,
      proper,
    )?.where((i) => !i.id.startsWith(own)).toList();
    if (items == null || items.isEmpty) continue;
    sections.add(
      Section(
        name: s.name,
        la: s.la,
        rite: s.rite,
        posture: s.posture,
        pos: s.pos,
        items: items,
      ),
    );
  }
  return _forDay(ordinary, day, rules, sections, id: 'today.${day.date}');
}

/// [sections] with each choice cut to the options [day] allows (rules/of_days.yaml).
Mass _forDay(
  Mass ordinary,
  CalendarDay day,
  DayRules rules,
  List<Section> sections, {
  String? id,
}) {
  final out = <Section>[];
  for (final s in sections) {
    final items = [
      if (s.name == 'Entrance') sungOrSaid(day),
      for (final i in s.items)
        if (i is Choice) ?rules.optionsFor(i, day) else i,
    ];
    if (items.isEmpty) continue;
    out.add(
      Section(
        name: s.name,
        la: s.la,
        rite: s.rite,
        posture: s.posture,
        pos: s.pos,
        items: items,
      ),
    );
  }
  if (id == null) {
    return Mass(
      id: ordinary.id,
      celebrationId: ordinary.celebrationId,
      form: ordinary.form,
      kind: ordinary.kind,
      rankLine: ordinary.rankLine,
      sections: out,
    );
  }
  return Mass(
    id: id,
    celebrationId: day.celebrationId,
    form: 'OF',
    kind: 'of',
    rankLine: [
      if (day.rank.isNotEmpty) day.rank,
      if (day.color.isNotEmpty) day.color,
    ].join(' · '),
    sections: out,
  );
}

/// The items of one section for today, or null to leave the section out.
List<Item>? _section(
  Section s,
  CalendarDay day,
  Map<String, List<Item>> r,
  Map<String, List<(String, List<Item>)>> m,
) {
  // The day's Roman Missal text, as a choice where it has several (R3.13).
  List<Item>? own(String slot, List<Item> Function(List<Item>) body) {
    final opts = m[slot];
    if (opts == null || opts.isEmpty) return null;
    if (opts.length == 1) return body(opts.single.$2);
    // Whole-Mass options share one pick: Mass 2 at the Collect means Mass 2 throughout.
    final byMass = opts.every(
      (o) => o.$1.startsWith('Mass') || o.$1.startsWith('Vigil'),
    );
    return [
      Choice(
        id: 'choice.${day.celebrationId}.$slot',
        source: 'missal-app',
        group: byMass
            ? '${day.celebrationId}.mass'
            : '${day.celebrationId}.$slot',
        label: s.name,
        options: [
          for (final (label, items) in opts)
            ChoiceOption(
              key: byMass ? label : '$slot:$label',
              label: label,
              items: body(items),
            ),
        ],
      ),
    ];
  }

  switch (s.name) {
    case 'Gloria':
      return hasGloria(day) ? s.items : null;
    case 'Creed':
      return hasCreed(day) ? s.items : null;
    case 'Entrance':
      return own('entrance', (a) => _antiphon(s, a)) ?? _antiphon(s);
    case 'Communion':
      return own('communion', (a) => _antiphon(s, a)) ?? _antiphon(s);
    case 'Collect':
      return own('collect', (p) => _prayer(s, p)) ?? _prayer(s);
    case 'Prayer over the Offerings':
      return own('offerings', (p) => _prayer(s, p)) ?? _prayer(s);
    case 'Prayer after Communion':
      return own('postcommunion', (p) => _prayer(s, p)) ?? _prayer(s);
    case 'Blessing':
      // In Lent, the Prayer over the People before the blessing.
      return own(
            'people',
            (p) => [for (final i in s.items) _withPeople(i, p)],
          ) ??
          s.items;
    case 'Preface':
      final dialogue = s.items.takeWhile((i) => i is! Rubric).toList();
      // The fixed dialogue comes before the choice, so the chips sit by the text that varies (Jason).
      final preface = own('preface', (p) => p);
      return preface != null
          ? [...dialogue, ...preface]
          : [
              ...dialogue,
              _note('preface', 'The priest says the Preface of the day.'),
            ];
    case 'Gospel Acclamation':
      if (r['acclamation'] != null) {
        return [
          ...?r['sequence'],
          ..._choose(
            day,
            r,
            'acclamation',
            s.name,
            (a) => [...s.items.whereType<Rubric>(), ...a],
          ),
        ];
      }
      return [
        ...?r['sequence'],
        ...s.items.whereType<Rubric>(),
        _note(
          'acclamation',
          'The Gospel Acclamation of the day (the Alleluia, or in Lent '
              'another acclamation) is not in the app yet.',
          'Gospel Acclamation: not in the app yet.',
        ),
      ];
    case 'First Reading':
      final extra = [
        for (final e in r.entries)
          if (!e.key.contains('~') &&
              !const {
                'any_from',
                'first_reading',
                'psalm',
                'second_reading',
                'gospel',
                'procession_gospel',
                'acclamation',
                'sequence',
              }.contains(e.key))
            ...e.value,
      ];
      final first = r['first_reading'];
      if (first == null && extra.isEmpty) return _missing(s, 'reading');
      return [
        ...?r['any_from'],
        if (first != null && extra.isEmpty)
          ..._choose(day, r, 'first_reading', s.name, (x) => _reading(s, x))
        else
          ..._reading(s, [...?first, ...extra]),
      ];
    case 'Second Reading':
      if (r['second_reading'] == null) return null;
      return _choose(day, r, 'second_reading', s.name, (x) => _reading(s, x));
    case 'Responsorial Psalm':
      if (r['psalm'] == null) return _missing(s, 'psalm');
      return _choose(day, r, 'psalm', s.name, (psalm) {
        if (psalm.any((i) => i is Line && i.who == _people)) return psalm;
        return [
          ...psalm.whereType<Cite>(),
          ...s.items.whereType<Rubric>(),
          ...psalm.where((i) => i is! Cite),
        ];
      });
    case 'Gospel':
      if (r['gospel'] == null) return _missing(s, 'gospel');
      return _choose(day, r, 'gospel', s.name, (x) => _gospel(s, x));
  }
  return s.items;
}

/// A slot as a section; where the Lectionary allows others, a [Choice] by citation (R3.13).
List<Item> _choose(
  CalendarDay day,
  Map<String, List<Item>> r,
  String slot,
  String label,
  List<Item> Function(List<Item>) body,
) {
  final keys = [
    slot,
    for (var i = 1; r.containsKey('$slot~$i'); i++) '$slot~$i',
  ];
  if (keys.length == 1) return body(r[slot]!);
  return [
    Choice(
      id: 'choice.${day.celebrationId}.$slot',
      source: 'missal-app',
      group: '${day.celebrationId}.$slot',
      label: label,
      options: [
        for (final k in keys)
          ChoiceOption(
            key: k,
            label: r[k]!.whereType<Cite>().firstOrNull?.en ?? k,
            items: body(r[k]!),
            missing: r[k]!.any((i) => i is Rubric && i.id.endsWith('.missing')),
          ),
      ],
    ),
  ];
}

List<Item> _missing(Section s, String what) => [
  _note(
    what,
    'Today\'s $what is not in the app yet; see the Lectionary.',
    'Not in the app yet.',
  ),
];

/// A blessing (each form, when [i] is the choice) with the Prayer over the People [p] after the greeting.
Item _withPeople(Item i, List<Item> p) {
  if (i is! Choice) return i;
  List<Item> add(List<Item> items) {
    final at =
        items.indexWhere((x) => x is Line && x.en == 'And with your spirit.') +
        1;
    return [
      ...items.take(at),
      _note('people', 'Prayer over the People'),
      ...p,
      ...items.skip(at),
    ];
  }

  return Choice(
    id: i.id,
    source: i.source,
    group: i.group,
    label: i.label,
    initial: i.initial,
    follows: i.follows,
    options: [
      for (final o in i.options)
        ChoiceOption(
          key: o.key,
          label: o.label,
          items: add(o.items),
          missing: o.missing,
          when: o.when,
          replaces: o.replaces,
        ),
    ],
  );
}

/// The Roman Missal's texts for [day]: slot -> (label, items) options; see README.md.
Map<String, List<(String, List<Item>)>> missalOptions(
  List<ProperVariant> variants,
  CalendarDay day,
) {
  const weekdays = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];
  var vs = variants;
  final today = weekdays[DateTime.parse(day.date).weekday - 1];
  if (vs.any((v) => v.seasons.any((x) => weekdays.contains(x.toLowerCase())))) {
    vs = [
      for (final v in vs)
        if (v.seasons.any((x) => x.toLowerCase() == today)) v,
    ];
  }
  String massName(String s) => switch (s) {
    'vigil' => 'Vigil Mass',
    'night' => 'Mass during the Night',
    'dawn' => 'Mass at Dawn',
    'day' => 'Mass during the Day',
    _ when int.tryParse(s) != null => 'Mass $s',
    _ => s,
  };
  final out = <String, List<(String, List<Item>)>>{};
  final seen = <String, Set<String>>{};
  for (final v in vs) {
    final mass = vs.length > 1 ? v.seasons.map(massName).join(' ') : '';
    for (final e in v.slots.entries) {
      final [base, ...rest] = e.key.split('~');
      final n = rest.isEmpty ? 0 : int.tryParse(rest.first) ?? 0;
      final text = e.value
          .map((i) => i is Line ? i.en : (i is Cite ? i.en : ''))
          .join('|');
      if (!seen.putIfAbsent(base, () => {}).add(text)) continue;
      final title = base == 'preface'
          ? e.value.whereType<Rubric>().firstOrNull?.en.replaceAll(':', '')
          : null;
      final label =
          title ??
          [
            mass,
            if (n > 0) 'Or ${n + 1}',
          ].where((x) => x.isNotEmpty).join(', ');
      out.putIfAbsent(base, () => []).add((
        label.isEmpty ? '1' : label,
        e.value,
      ));
    }
  }
  return out;
}

/// An antiphon: [today]'s in its place, or a note.
List<Item> _antiphon(Section s, [List<Item>? today]) {
  final out = <Item>[];
  var skipping = false;
  for (final i in s.items) {
    if (i is Cite) {
      if (today != null) {
        out.addAll(today);
      } else {
        out.add(
          _note(
            '${s.name}.antiphon',
            'The ${s.name} Antiphon of the day is not in the app yet.',
            'Antiphon: not in the app yet.',
          ),
        );
      }
      skipping = true;
      continue;
    }
    if (skipping && i is Line && i.who == 'Ch') continue;
    skipping = false;
    out.add(i);
  }
  return out;
}

/// A presidential prayer: "Let us pray", silence, [today]'s prayer; else a note.
List<Item> _prayer(Section s, [List<Item>? today]) {
  if (today != null) {
    final head = s.items.takeWhile((i) => i is! Line || i.en == 'Let us pray.');
    return [...head, ...today];
  }
  final out = <Item>[];
  var noted = false;
  for (final i in s.items) {
    final keep =
        i is! Line ||
        i.en == 'Let us pray.' ||
        (i.who == _people && i.en == 'Amen.');
    if (keep) {
      out.add(i);
    } else if (!noted) {
      out.add(
        _note(
          s.name,
          'The priest says the ${s.name} of the day (not in the app yet).',
          'Not in the app yet.',
        ),
      );
      noted = true;
    }
  }
  return out;
}

/// A reading: the section's note and closing dialogue around today's text.
List<Item> _reading(Section s, List<Item> today) {
  // The stand-in note goes when the Lectionary's own text is shown.
  final lectionary = today.any((i) => i.source == 'usccb-readings');
  final rubrics = s.items
      .takeWhile((i) => i is Rubric)
      .where((i) => !(lectionary && (i as Rubric).en.contains('stand-ins')));
  final closing = s.items.reversed.take(2).toList().reversed;
  return [...rubrics, ...today, ...closing];
}

List<Item> _gospel(Section s, List<Item> today) {
  final cite = today.whereType<Cite>().firstOrNull?.en ?? '';
  final first = cite.split(' ').first;
  final book =
      _gospelBooks[first] ?? (_gospelBooks.containsValue(first) ? first : null);
  final out = <Item>[];
  var replaced = false;
  for (final i in s.items) {
    if (i is Line && i.en.startsWith('A reading from the holy Gospel')) {
      out.add(
        Line(
          id: i.id,
          source: i.source,
          who: i.who,
          voice: i.voice,
          la: i.la,
          en: book == null
              ? 'A reading from the holy Gospel.'
              : 'A reading from the holy Gospel according to $book.',
          pos: i.pos,
          up: i.up,
        ),
      );
    } else if (i is Cite || (i is Line && i.source == 'bible')) {
      if (!replaced) out.addAll(today);
      replaced = true;
    } else {
      out.add(i);
    }
  }
  return out;
}
