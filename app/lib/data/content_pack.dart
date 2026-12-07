import 'package:sqlite3/sqlite3.dart';

import '../domain/model.dart';

/// Read-only access to one content pack built by `content/` (design §3.3).
class ContentPack {
  ContentPack._(this._db);

  /// Opens the pack file at [path] read-only.
  factory ContentPack.open(String path) =>
      ContentPack._(sqlite3.open(path, mode: OpenMode.readOnly));

  final Database _db;

  /// Pack metadata: id, version, form, license, schema.
  Map<String, String> get info => {
    for (final r in _db.select('SELECT key, value FROM pack'))
      r['key'] as String: r['value'] as String,
  };

  /// Sources and licenses of everything in the pack (R11.1).
  List<({String id, String name, String license, bool restricted})>
  get sources => [
    for (final r in _db.select(
      'SELECT id, name, license, restricted FROM source ORDER BY id',
    ))
      (
        id: r['id'] as String,
        name: r['name'] as String,
        license: r['license'] as String,
        restricted: (r['restricted'] as int) == 1,
      ),
  ];

  List<String> get massIds => [
    for (final r in _db.select('SELECT id FROM mass ORDER BY id'))
      r['id'] as String,
  ];

  /// A whole Mass or null; [forms] false gives the sections as stored.
  Mass? mass(String id, {bool forms = true}) {
    final m = _db.select('SELECT * FROM mass WHERE id = ?', [id]);
    if (m.isEmpty) return null;
    final items = <int, List<Item>>{};
    for (final r in _db.select(
      'SELECT * FROM item WHERE mass_id = ? ORDER BY section_idx, idx',
      [id],
    )) {
      items.putIfAbsent(r['section_idx'] as int, () => []).add(_item(r));
    }
    final stored = [
      for (final r in _db.select(
        'SELECT * FROM section WHERE mass_id = ? ORDER BY idx',
        [id],
      ))
        Section(
          name: r['name'] as String,
          la: r['la'] as String,
          rite: r['rite'] as String,
          posture: parsePosture(r['posture'] as String) ?? Posture.stand,
          pos: r['pos'] as String,
          items: items[r['idx'] as int] ?? const [],
        ),
    ];
    final row = m.first;
    return Mass(
      id: id,
      celebrationId: row['celebration_id'] as String,
      form: row['form'] as String,
      kind: row['kind'] as String,
      rankLine: row['rank_line'] as String,
      sections: forms ? foldForms(stored) : stored,
    );
  }

  /// Celebrations that have 1962 Propers in this pack.
  List<String> get properCelebrationIds => [
    for (final r in _db.select(
      'SELECT DISTINCT celebration_id FROM proper_variant ORDER BY 1',
    ))
      r['celebration_id'] as String,
  ];

  /// One celebration's Propers, one entry per seasonal variant.
  List<ProperVariant> propers(String celebrationId) {
    final slots = <int, Map<String, List<Item>>>{};
    for (final r in _db.select(
      'SELECT p.*, x.la, x.en, x.brief FROM proper p JOIN text x ON x.id = p.text_id '
      'WHERE p.celebration_id = ? ORDER BY p.variant, p.slot_idx, p.idx',
      [celebrationId],
    )) {
      slots
          .putIfAbsent(r['variant'] as int, () => {})
          .putIfAbsent(r['slot'] as String, () => [])
          .add(_properItem(r));
    }
    return [
      for (final r in _db.select(
        'SELECT * FROM proper_variant WHERE celebration_id = ? ORDER BY variant',
        [celebrationId],
      ))
        ProperVariant(
          seasons: [
            for (final s in (r['seasons'] as String).split(','))
              if (s.isNotEmpty) s,
          ],
          preface: r['preface'] as String,
          rankLine: r['rank_line'] as String,
          slots: slots[r['variant'] as int] ?? const {},
        ),
    ];
  }

  /// What is celebrated on [date] in [form], or null outside the pack's range.
  CalendarDay? day(DateTime date, {String form = 'TLM'}) {
    final iso =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final rows = _db.select(
      'SELECT c.*, t.la, t.en FROM calendar c '
      'JOIN calendar_title t USING (celebration_id) '
      'WHERE c.date = ? AND c.form = ?',
      [iso, form],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    final options = [
      for (final id in ((r['options'] as String?) ?? '').split(','))
        if (id.isNotEmpty)
          (
            id: id,
            titleEn:
                _db.select(
                      'SELECT en FROM calendar_title WHERE celebration_id = ?',
                      [id],
                    ).firstOrNull?['en']
                    as String? ??
                '',
          ),
    ];
    return CalendarDay(
      date: iso,
      form: form,
      celebrationId: r['celebration_id'] as String,
      titleLa: r['la'] as String,
      titleEn: r['en'] as String,
      rank: r['rank'] as String,
      color: r['color'] as String,
      season: r['season'] as String,
      commemorationId: r['commemoration_id'] as String?,
      options: options,
      sundayCycle: r['sunday_cycle'] as String?,
      weekdayCycle: r['weekday_cycle'] as String?,
      holyDay: r['holy_day'] as String?,
      readingsId: r['readings_id'] as String?,
    );
  }

  /// Modern Mass: [day]'s readings (task 1.6a); see README.md for which set wins.
  ProperVariant? readings(CalendarDay day) {
    final id = day.readingsId;
    if (id == null) return null;
    final cycles = {day.sundayCycle, day.weekdayCycle};
    ProperVariant? best;
    for (final v in propers(id)) {
      if (!v.seasons.every(cycles.contains)) continue;
      if (best == null || v.seasons.length > best.seasons.length) best = v;
    }
    return best;
  }

  /// The Library's prayers, in shelf order (empty if this pack has none).
  List<Prayer> get prayers {
    final lines = <String, List<Line>>{};
    for (final r in _db.select(
      'SELECT * FROM prayer_line ORDER BY prayer_id, idx',
    )) {
      lines
          .putIfAbsent(r['prayer_id'] as String, () => [])
          .add(
            Line(
              id: r['id'] as String,
              source: 'traditional',
              who: (r['who'] as String?) ?? '',
              voice: Voice.aloud,
              la: (r['la'] as String?) ?? '',
              en: r['en'] as String,
            ),
          );
    }
    return [
      for (final r in _db.select('SELECT * FROM prayer ORDER BY idx'))
        Prayer(
          id: r['id'] as String,
          group: r['grp'] as String,
          en: r['en'] as String,
          la: r['la'] as String?,
          note: r['note'] as String?,
          source: r['source'] as String,
          checked: (r['checked'] as int) == 1,
          lines: lines[r['id'] as String] ?? const [],
        ),
    ];
  }

  static Item _properItem(Row r) {
    final id = r['id'] as String;
    final source = r['source_id'] as String;
    return switch (r['t'] as String) {
      'mark' => _mark(id, source, r['en'] as String),
      'cite' => Cite(id: id, source: source, en: r['en'] as String),
      'rub' => Rubric(
        id: id,
        source: source,
        en: r['en'] as String,
        brief: r['brief'] as String?,
      ),
      _ => Line(
        id: id,
        source: source,
        who: r['who'] as String,
        voice: Voice.aloud,
        la: r['la'] as String,
        en: r['en'] as String,
      ),
    };
  }

  static Item _item(Row r) {
    final id = r['id'] as String;
    final source = r['source_id'] as String;
    final pos = r['pos'] as String?;
    final up = parsePosture(r['up'] as String?);
    return switch (r['t'] as String) {
      'line' => Line(
        id: id,
        source: source,
        who: r['who'] as String,
        voice: parseVoice(r['voice'] as String?),
        la: r['la'] as String,
        en: r['en'] as String,
        consecration: (r['consecration'] as int) == 1,
        pos: pos,
        up: up,
      ),
      'bell' => Bell(
        id: id,
        source: source,
        label: r['en'] as String,
        rings: r['rings'] as int,
      ),
      'mark' => _mark(id, source, r['en'] as String),
      'cite' => Cite(
        id: id,
        source: source,
        en: r['en'] as String,
        pos: pos,
        up: up,
      ),
      _ => Rubric(
        id: id,
        source: source,
        en: r['en'] as String,
        brief: r['brief'] as String?,
        pos: pos,
        up: up,
      ),
    };
  }

  // A mark's en is "kind" or "kind:text" (README.md).
  static Mark _mark(String id, String source, String en) {
    final at = en.indexOf(':');
    return Mark(
      id: id,
      source: source,
      kind: at < 0 ? en : en.substring(0, at),
      text: at < 0 ? '' : en.substring(at + 1),
    );
  }

  void close() => _db.close();
}

/// Sections stored as forms of one part become one [Choice] (R3.13); naming in README.md.
List<Section> foldForms(List<Section> stored) {
  final out = <Section>[];
  final groups = <String>{};
  for (var k = 0; k < stored.length; k++) {
    final s = stored[k];
    final at = s.name.indexOf('~');
    if (at < 0) {
      out.add(s);
      continue;
    }
    final name = s.name.substring(0, at);
    final forms = <Section>[s];
    while (k + 1 < stored.length && stored[k + 1].name.startsWith('$name~')) {
      forms.add(stored[++k]);
    }
    final slug = name.toLowerCase().replaceAll(' ', '-');
    String? shared;
    String? initial;
    final options = <ChoiceOption>[];
    for (final f in forms) {
      var label = f.name.substring(at + 1);
      String? when;
      final h = label.indexOf('#');
      if (h >= 0) {
        when = label.substring(h + 1);
        label = label.substring(0, h);
      }
      final g = label.indexOf('@');
      if (g >= 0) {
        shared = label.substring(g + 1);
        label = label.substring(0, g);
      }
      if (label.startsWith('*')) {
        label = label.substring(1);
        initial = label;
      }
      options.add(
        ChoiceOption(
          key: label,
          label: label,
          items: f.items,
          when: when?.replaceFirst('!', ''),
          replaces: when?.startsWith('!') ?? false,
        ),
      );
    }
    final group = 'order.${shared ?? slug}';
    out.add(
      Section(
        name: name,
        la: s.la,
        rite: s.rite,
        posture: s.posture,
        pos: s.pos,
        items: [
          Choice(
            id: 'choice.order.$slug',
            source: 'missal-app',
            group: group,
            label: name,
            options: options,
            initial: initial,
            follows: !groups.add(group),
          ),
        ],
      ),
    );
  }
  return out;
}
