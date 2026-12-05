// Parts of the Mass shelf of the Library (R7.3): what each part is, what
// you do, and how the two forms differ. Our own text, from mock-up v4.
// Pure Dart, no Flutter imports.

class MassPart {
  const MassPart({
    required this.id,
    required this.group,
    required this.en,
    this.la,
    this.what,
    this.you,
    this.modern,
    this.latin,
  });

  final String id;
  final String group;
  final String en;
  final String? la;

  /// Null while the entry is not written yet.
  final String? what;
  final String? you;
  final String? modern;
  final String? latin;
}

const massParts = <MassPart>[
  MassPart(
    id: 'foot',
    group: 'Before Mass begins',
    en: 'Prayers at the Foot of the Altar',
    la: 'Preces ad pedem altaris',
    what: 'The priest and servers pray Psalm 42 and the Confiteor at the bottom of the altar steps before going up to the altar. It is a preparation: asking to be made worthy to approach.',
    you: 'Kneel. You may pray the psalm quietly along with the servers.',
    modern: 'No direct equivalent; the Penitential Act plays a similar role.',
    latin: 'Said quietly by priest and servers at every Low Mass.',
  ),
  MassPart(
    id: 'entrance',
    group: 'Introductory Rites',
    en: 'Entrance Antiphon / Introit',
    la: 'Introitus',
    what: 'A short sung verse, usually from the Psalms, that sets the theme of the day. Historically it was a whole psalm sung during the entrance procession.',
    you: 'Stand (modern) or kneel (Low Mass). Often replaced by a hymn in parishes.',
    modern: 'Sung during the procession, or replaced by a hymn.',
    latin: 'Read by the priest at the Epistle side; sung by the choir at High Mass.',
  ),
  MassPart(
    id: 'greeting',
    group: 'Introductory Rites',
    en: 'Sign of the Cross and Greeting',
    la: 'Signum crucis et salutatio',
    what: 'The Mass opens in the name of the Trinity, and the priest greets the people with a blessing taken from St Paul.',
    you:
        'Stand, make the Sign of the Cross, and answer “And with your spirit.”',
    modern: 'At the chair, facing the people.',
    latin: 'Begins the Prayers at the Foot of the Altar.',
  ),
  MassPart(
    id: 'confiteor',
    group: 'Introductory Rites',
    en: 'Penitential Act (Confiteor)',
    la: 'Confiteor',
    what: 'A confession of sin made together before the sacred mysteries. “Confiteor” means “I confess.”',
    you: 'Strike your breast three times at “through my fault.”',
    modern: 'One of three forms, chosen by the priest.',
    latin: 'Said twice: first by the priest, then by the servers.',
  ),
  MassPart(
    id: 'kyrie',
    group: 'Introductory Rites',
    en: 'Kyrie',
    la: 'Kyrie, eleison',
    what: '“Lord, have mercy” in Greek, the oldest language of the Roman liturgy. A cry for mercy addressed to Christ.',
    you: 'Repeat each line after the priest or cantor.',
    modern: 'Six-fold, often in English.',
    latin: 'Nine-fold, always in Greek.',
  ),
  MassPart(
    id: 'gloria',
    group: 'Introductory Rites',
    en: 'Gloria',
    la: 'Gloria in excelsis Deo',
    what: 'An ancient hymn of praise that begins with the song of the angels at Bethlehem.',
    you: 'Sing or say it together. Bow your head at the name of Jesus.',
    modern: 'Sung on Sundays outside Advent and Lent, and on feasts.',
    latin: 'Intoned by the priest at the center of the altar.',
  ),
  MassPart(
    id: 'collect',
    group: 'Introductory Rites',
    en: 'Collect',
    la: 'Collecta / Oratio',
    what: 'The opening prayer of the day. It “collects” the prayers of everyone present into one.',
    you: 'Pray silently, then answer “Amen.”',
    modern: 'Said aloud at the chair.',
    latin: 'Said at the Epistle side; there may be more than one.',
  ),
  MassPart(
    id: 'readings',
    group: 'Liturgy of the Word',
    en: 'Readings and Psalm',
  ),
  MassPart(id: 'gospel', group: 'Liturgy of the Word', en: 'Gospel'),
  MassPart(id: 'creed', group: 'Liturgy of the Word', en: 'Creed'),
  // The modern name first, like the Canon's entry (R3.21).
  MassPart(
    id: 'offertory',
    group: 'Liturgy of the Eucharist',
    en: 'Preparation of the Gifts / Offertory',
  ),
  MassPart(
    id: 'canon',
    group: 'Liturgy of the Eucharist',
    en: 'Eucharistic Prayer / Canon',
  ),
  MassPart(
    id: 'consecration',
    group: 'Liturgy of the Eucharist',
    en: 'Consecration',
  ),
  MassPart(id: 'communion', group: 'Liturgy of the Eucharist', en: 'Communion'),
  MassPart(
    id: 'dismissal',
    group: 'Concluding Rites',
    en: 'Dismissal and Blessing',
  ),
  MassPart(id: 'lastgospel', group: 'Concluding Rites', en: 'Last Gospel'),
];
