// The Season theme's branch for each kind of day, in both forms (R22.5, task 10.1).

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/domain/season_motif.dart';

CalendarDay _day(
  String form,
  String color,
  String season, {
  String id = 'x',
  String title = '',
}) => CalendarDay(
  date: '2026-12-02',
  form: form,
  celebrationId: id,
  titleLa: '',
  titleEn: title,
  rank: '',
  color: color,
  season: season,
  commemorationId: null,
);

void main() {
  final cases = <(String, CalendarDay, SeasonMotif)>[
    ('1962 Advent weekday', _day('TLM', 'violet', 'Advent'), .evergreen),
    ('modern Advent weekday', _day('OF', 'violet', 'Advent'), .evergreen),
    ('1962 Christmas', _day('TLM', 'white', 'Christmastide'), .holly),
    ('modern Christmas', _day('OF', 'white', 'Christmas Time'), .holly),
    ('1962 Passiontide', _day('TLM', 'violet', 'Passiontide'), .thorns),
    ('modern Lent', _day('OF', 'violet', 'Lent'), .thorns),
    ('Laetare', _day('TLM', 'rose', 'Lent'), .rose),
    ('Gaudete', _day('OF', 'rose', 'Advent'), .rose),
    ('1962 Easter', _day('TLM', 'white', 'Eastertide'), .lily),
    ('modern Easter', _day('OF', 'white', 'Easter Time'), .lily),
    (
      'Pentecost',
      _day('OF', 'red', 'Easter Time', title: 'Pentecost Sunday'),
      .flames,
    ),
    (
      'a martyr',
      _day('TLM', 'red', 'Time after Pentecost', title: 'St. Catharine'),
      .palm,
    ),
    (
      'Palm Sunday',
      _day('OF', 'red', 'Lent', title: 'Palm Sunday of the Passion'),
      .palm,
    ),
    ('a Requiem', _day('TLM', 'black', 'Time after Pentecost'), .cypress),
    (
      'All Souls in violet',
      _day('OF', 'violet', 'Ordinary Time', id: 'of.sanct.11-02'),
      .cypress,
    ),
    ('modern Ordinary Time', _day('OF', 'green', 'Ordinary Time'), .olive),
    (
      '1962 Sunday after Pentecost',
      _day('TLM', 'green', 'Time after Pentecost'),
      .olive,
    ),
  ];
  for (final (name, day, motif) in cases) {
    test('$name: ${motif.name}', () => expect(seasonMotif(day), motif));
  }
}
