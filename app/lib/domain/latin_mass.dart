// The day's 1962 Mass: the one Mass the core pack holds in full (Dec 8, as a
// Low, High or Solemn High Mass) with the day's Propers in place of Dec 8's,
// sung or said as the kind of Mass needs. Pure Dart, no Flutter imports.

import 'model.dart';

/// Our season names -> the Divinum Officium season names on Proper variants.
const _doSeasons = {
  'Advent': ['Adventus'],
  'Christmastide': ['Nativitatis', 'Epiphaniæ'],
  'Time after Epiphany': ['post Epiphaniam'],
  'Septuagesima': ['Septuagesimæ'],
  'Lent': ['Quadragesimæ'],
  'Passiontide': ['Passionis'],
  'Eastertide': [
    'Octava Paschæ',
    'post Octavam Paschæ',
    'Octava Ascensionis',
    'Octava Pentecostes',
  ],
  'Time after Pentecost': ['post Pentecosten'],
};

/// The Gradual's part named for what is said: a Tract from Septuagesima to Easter, Alleluias only in Eastertide (R3.22).
String gradualName(String name, String season) {
  if (name != 'Gradual and Alleluia') return name;
  if (_lenten.contains(season)) return 'Gradual and Tract';
  if (season == 'Eastertide') return 'Alleluia';
  return name;
}

const _lenten = {'Septuagesima', 'Lent', 'Passiontide'};

/// The variant of a celebration's Propers for [season].
ProperVariant? variantFor(List<ProperVariant> variants, String season) {
  if (variants.isEmpty) return null;
  final names = _doSeasons[season] ?? const [];
  return variants.firstWhere(
    (v) => v.seasons.any(names.contains),
    orElse: () => variants.first,
  );
}

bool _requiem(CalendarDay d) =>
    d.celebrationId.contains('11-02') || d.celebrationId.contains('defunct');

const _penitential = {'Advent', 'Septuagesima', 'Lent', 'Passiontide'};

/// Gloria (1960 rubrics, simplified); the rule is in README.md.
bool latinGloria(CalendarDay d) {
  if (_requiem(d)) return false;
  final temporal = d.celebrationId.startsWith('tlm.temp.');
  if (temporal && _penitential.contains(d.season)) return false;
  if (d.rank == 'IV class' &&
      d.season != 'Eastertide' &&
      d.season != 'Christmastide') {
    return false;
  }
  return true;
}

/// Credo (simplified): Sundays and I class days, not in Requiems.
bool latinCredo(CalendarDay d) =>
    !_requiem(d) && (d.celebrationId.endsWith('-0') || d.rank == 'I class');

/// The pseudo-celebration holding the Preface [name]; none means the Common Preface.
String prefaceId(String? name) =>
    'tlm.prefatio.${name == null || name.isEmpty ? 'Communis' : name}';

/// The kinds of Latin Mass, as shown after the date (R1.2).
const kindNames = {
  'low': 'Low Mass',
  'high': 'High Mass',
  'solemn': 'Solemn High Mass',
};

/// Whether Asperges section [name] is said on [day] (R3.11); see README.md.
bool _sprinkling(String name, CalendarDay day) {
  if (name != 'Asperges' && name != 'Vidi aquam') return true;
  final sunday = DateTime.parse(day.date).weekday == DateTime.sunday;
  final easter = day.season == 'Eastertide';
  return sunday && (name == 'Vidi aquam') == easter;
}

/// How a line of Proper [slot] is said at a Mass of [kind] (tasks 4.2, 4.3); see README.md.
Line styleProper(String kind, String slot, Line l) {
  Line as(String who, Voice voice) => Line(
    id: l.id,
    source: l.source,
    who: who,
    voice: voice,
    la: l.la,
    en: l.en,
    consecration: l.consecration,
    pos: l.pos,
    up: l.up,
  );
  final priest = l.who == 'P';
  if (slot == 'secreta') {
    if (priest) return as('P', Voice.silent);
    return kind == 'low' ? l : as('℟', Voice.sung);
  }
  if (kind == 'low') return l;
  final solemn = kind == 'solemn';
  switch (slot) {
    case 'introitus' ||
        'graduale' ||
        'sequentia' ||
        'offertorium' ||
        'communio':
      return l.voice == Voice.silent ? l : as('Ch', Voice.sung);
    case 'collect' || 'postcommunio':
      return priest ? as('P', Voice.sung) : as('℟', Voice.sung);
    case 'lectio':
      return priest ? as(solemn ? 'Sd' : 'P', Voice.sung) : l;
    case 'evangelium':
      if (l.la.startsWith('Per evangélica')) return as('P', Voice.silent);
      if (l.la.startsWith('Glória tibi')) return as('℟', Voice.sung);
      return priest ? as(solemn ? 'D' : 'P', Voice.sung) : l;
    case 'prefatio':
      return priest ? as('P', Voice.sung) : l;
  }
  return l;
}

/// The day's Gospel with its answers, copied from Dec 8's Gospel with IDs of their own.
List<Item> _gospelAnswers(Mass template, List<Item> gospel) {
  if (gospel.whereType<Line>().isEmpty ||
      gospel.any((i) => i is Line && i.la.startsWith('Glória tibi'))) {
    return gospel;
  }
  final own = '${template.celebrationId}.evangelium.';
  final lines = template.sections
      .expand((s) => s.items)
      .whereType<Line>()
      .where((l) => l.id.startsWith(own));
  Line? copy(String start, String id) {
    for (final l in lines) {
      if (!l.la.startsWith(start)) continue;
      return Line(
        id: 'tlm.ord.evangelium.$id',
        source: l.source,
        who: l.who,
        voice: l.voice,
        la: l.la,
        en: l.en,
      );
    }
    return null;
  }

  final gloria = copy('Glória tibi', 'gloria-tibi');
  final laus = copy('Laus tibi', 'laus-tibi');
  final per = copy('Per evangélica', 'per-evangelica');
  final first = gospel.indexWhere((i) => i is Line);
  return [
    ...gospel.take(first + 1),
    ?gloria,
    ...gospel.skip(first + 1),
    ?laus,
    ?per,
  ];
}

/// Today's Latin Mass: [template] with [propers] and [preface]; Dec 8 keeps its own.
Mass todaysLatinMass(
  Mass template,
  CalendarDay day,
  ProperVariant? propers, {
  List<Item>? preface,
}) {
  final own = day.celebrationId == template.celebrationId;
  final kind = template.kind;
  final prefix = '${template.celebrationId}.';
  final slots = propers?.slots ?? const <String, List<Item>>{};
  Iterable<Item> styled(String slot, Iterable<Item> items) =>
      items.map((i) => i is Line ? styleProper(kind, slot, i) : i);
  final sections = <Section>[];
  for (final s in template.sections) {
    if (!own && s.name == 'Gloria' && !latinGloria(day)) continue;
    if (!own && s.name == 'Credo' && !latinCredo(day)) continue;
    if (!_sprinkling(s.name, day)) continue;
    final passion = s.name == 'Asperges' && day.season == 'Passiontide';
    final items = <Item>[];
    String? run; // the Proper slot being replaced
    for (final i in s.items) {
      if (passion &&
          i is Line &&
          (i.la.startsWith('Glória Patri') || i.la.startsWith('Sicut erat'))) {
        continue;
      }
      final slot = i.id.startsWith(prefix)
          ? i.id.substring(prefix.length).split('.').first
          : null;
      if (slot == null) {
        run = null;
        items.add(i);
        continue;
      }
      if (own) {
        items.addAll(styled(slot, [i]));
        continue;
      }
      if (slot == run) continue;
      run = slot;
      if (slot == 'prefatio' && preface != null && preface.isNotEmpty) {
        items.addAll(styled(slot, preface));
        continue;
      }
      if (slot == 'prefatio') {
        final name = propers?.preface ?? '';
        items.add(
          Rubric(
            id: 'today.preface',
            source: 'missal-app',
            en:
                'The priest says the Preface of the day'
                '${name.isEmpty ? '' : ' ($name)'}; it is not in the app yet.',
            brief: 'Preface of the day: not in the app yet.',
          ),
        );
        continue;
      }
      var day0 = slots[slot] ?? const <Item>[];
      if (slot == 'evangelium') day0 = _gospelAnswers(template, day0);
      items.addAll(styled(slot, day0));
      if (slot == 'graduale') {
        items.addAll(styled('sequentia', slots['sequentia'] ?? const []));
      }
    }
    if (items.isEmpty) continue;
    sections.add(
      Section(
        name: gradualName(s.name, day.season),
        la: s.la,
        rite: s.rite,
        posture: s.posture,
        pos: s.pos,
        items: items,
      ),
    );
  }
  return Mass(
    id: own ? template.id : 'today.${day.date}',
    celebrationId: day.celebrationId,
    form: 'TLM',
    kind: kind,
    rankLine: own
        ? template.rankLine
        : [
            day.rank,
            if (day.color.isNotEmpty) day.color,
            kindNames[kind] ?? 'Low Mass',
          ].join(' · '),
    sections: sections,
  );
}
