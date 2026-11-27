// Which branch the Season theme draws for a day: olive, evergreen, holly and so on
// (R22.5, design §9.1, task 10.1). The order of the checks is in README.md.

import 'model.dart';

/// The Season theme's branch; each name matches a drawing in assets/themes/season/.
enum SeasonMotif {
  olive,
  evergreen,
  holly,
  thorns,
  rose,
  lily,
  flames,
  palm,
  cypress,
}

const _lent = {'Lent', 'Passiontide', 'Septuagesima'};
const _easter = {'Eastertide', 'Easter Time', 'Easter Triduum'};

/// The branch for [d], in either form.
SeasonMotif seasonMotif(CalendarDay d) {
  final s = d.season;
  if (d.color == 'black' ||
      d.celebrationId.contains('11-02') ||
      d.celebrationId.contains('defunct')) {
    return SeasonMotif.cypress;
  }
  if (d.color == 'red' && d.titleEn.contains('Pentecost')) {
    return SeasonMotif.flames;
  }
  if (d.color == 'rose') return SeasonMotif.rose;
  if (d.color == 'red') return SeasonMotif.palm;
  if (s == 'Advent') return SeasonMotif.evergreen;
  if (s.startsWith('Christmas')) return SeasonMotif.holly;
  if (_lent.contains(s)) return SeasonMotif.thorns;
  if (_easter.contains(s)) return SeasonMotif.lily;
  return SeasonMotif.olive;
}
