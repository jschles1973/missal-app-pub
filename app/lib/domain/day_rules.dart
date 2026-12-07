// Which days change a part of the modern Mass (R3.24-R3.26): the rules from
// content/rules/of_days.yaml, carried in the of-ordinary-en pack. Pure Dart.

import 'dart:convert';

import 'model.dart';

/// One rule: any listed season, celebration id, rank or title word matches a day.
class DayRule {
  const DayRule({
    this.seasons = const [],
    this.ids = const [],
    this.ranks = const [],
    this.titles = const [],
  });

  factory DayRule.fromJson(Map<String, Object?> j) {
    List<String> list(String k) => [...?(j[k] as List?)?.cast<String>()];
    return DayRule(
      seasons: list('seasons'),
      ids: list('ids'),
      ranks: list('ranks'),
      titles: list('titles'),
    );
  }

  final List<String> seasons, ids, ranks, titles;

  bool matches(CalendarDay d) =>
      seasons.contains(d.season) ||
      ids.contains(d.celebrationId) ||
      ranks.contains(d.rank) ||
      titles.any((w) => RegExp('\\b$w\\b').hasMatch(d.titleEn));
}

/// The rules by name; a Solemn Blessing's rule is named "solemn-" and its number in the Missal.
class DayRules {
  const DayRules(this.rules);

  /// The pack's JSON (key day_rules), or no rules.
  factory DayRules.parse(String? json) {
    if (json == null) return const DayRules({});
    final j = jsonDecode(json) as Map<String, Object?>;
    final out = <String, DayRule>{};
    for (final e in j.entries) {
      if (e.key == 'solemn-blessings') {
        for (final b in (e.value as Map<String, Object?>).entries) {
          out['solemn-${b.key}'] = DayRule.fromJson(
            b.value as Map<String, Object?>,
          );
        }
      } else {
        out[e.key] = DayRule.fromJson(e.value as Map<String, Object?>);
      }
    }
    return DayRules(out);
  }

  final Map<String, DayRule> rules;

  bool matches(String name, CalendarDay d) => rules[name]?.matches(d) ?? false;

  /// [c]'s options for [d]: ruled options on their days only; a matched `replaces` drops others.
  Choice? optionsFor(Choice c, CalendarDay d) {
    final fits = [
      for (final o in c.options)
        if (o.when == null || matches(o.when!, d)) o,
    ];
    final by = fits.where((o) => o.replaces).map((o) => o.label).toSet();
    // A replacing option drops the everyday one of its name, or, if none has it, all of them.
    final named = fits.any((o) => o.when == null && by.contains(o.label));
    bool dropped(ChoiceOption o) =>
        o.when == null && by.isNotEmpty && (!named || by.contains(o.label));
    final shown = [
      for (final o in fits)
        if (!dropped(o)) o,
    ];
    if (shown.isEmpty) return null;
    if (shown.length == c.options.length) return c;
    return Choice(
      id: c.id,
      source: c.source,
      group: c.group,
      label: c.label,
      options: shown,
      initial: shown.any((o) => o.key == c.initial) ? c.initial : null,
      follows: c.follows,
    );
  }
}
