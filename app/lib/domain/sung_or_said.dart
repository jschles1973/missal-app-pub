// Sung or Said: one pick for the antiphons, psalm and Gospel Acclamation of the
// modern Mass; sung = the cantor leads, said = the reader (R3.30). Pure Dart.

import 'assembler.dart';
import 'model.dart';

const sungOrSaidGroup = 'order.sung-or-said';

/// The parts the pick changes.
const sungOrSaidParts = {
  'Entrance',
  'Responsorial Psalm',
  'Gospel Acclamation',
  'Communion',
};

/// Sung on Sundays and solemnities, said on other days, until the user picks.
bool sungDay(CalendarDay d) =>
    const {'Sunday', 'Solemnity', 'Octave of Easter'}.contains(d.rank);

/// The pick's chips, shown once at the start of the Mass.
Choice sungOrSaid(CalendarDay d) => Choice(
  id: 'choice.$sungOrSaidGroup',
  source: 'missal-app',
  group: sungOrSaidGroup,
  label: 'Psalm and antiphons',
  options: const [
    ChoiceOption(key: 'Sung', label: 'Sung', items: []),
    ChoiceOption(key: 'Said', label: 'Said', items: []),
  ],
  initial: sungDay(d) ? 'Sung' : 'Said',
);

/// 'Sung' or 'Said' for [mass]; null when it has no such pick (the Latin Mass).
String? sungOrSaidPick(Mass mass, String? Function(String group) saved) {
  for (final s in mass.sections) {
    for (final c in s.items.whereType<Choice>()) {
      if (c.group == sungOrSaidGroup) return pickFor(c, saved(c.group));
    }
  }
  return null;
}

/// [i] as the pick has it in one of [sungOrSaidParts]: said, the cantor's lines go to the reader.
Item asPicked(Item i, String pick) {
  if (pick != 'Said' || i is! Line || i.who == 'M') return i;
  if (i.who != 'Ch' && i.voice != Voice.sung) return i;
  return Line(
    id: i.id,
    source: i.source,
    who: i.who == 'Ch' ? 'L' : i.who,
    voice: i.voice == Voice.sung ? Voice.aloud : i.voice,
    la: i.la,
    en: i.en,
    pos: i.pos,
    up: i.up,
  );
}

/// The diagram follows the pick: the cantor at the ambo when sung, the reader when said.
String posAsPicked(String pos, String section, String pick) =>
    switch ((pos, pick)) {
      ('ambo-psalm', 'Said') => 'ambo',
      ('ambo', 'Sung') when section == 'Gospel Acclamation' => 'ambo-psalm',
      _ => pos,
    };
