// Where everyone stands in each diagram position, on the fixed sanctuary plan (R5.3).
// Coordinates are map units in a 200 x 128 frame; the plan is Jason's, locked in 2026-11-05.
// The mock-up with every position: /mnt/project-files/diagram-plan/index.html.

/// One person: x, y and the way they face ('up' is toward the high altar, '' for no arrow).
typedef Pip = (double, double, String);

/// A diagram position: the priest, the servers, an optional reader or cantor, the book, a caption.
typedef Spot = ({
  Pip p,
  List<Pip> s,
  Pip? l,
  (double, double)? book,
  String cap,
});

/// The deacon and subdeacon at Solemn High Mass (R3.12), with the servers and book moved to suit.
typedef Ministers = ({
  Pip d,
  Pip sd,
  List<Pip> s,
  (double, double)? book,
  String cap,
});

// The Missal on the Epistle and Gospel sides of the high altar.
const epistleBook = (128.0, 15.0), gospelBook = (73.0, 15.0);
const _kneelAtFoot = <Pip>[(66, 88, 'up'), (134, 88, 'up')];
const _kneelBelow = <Pip>[(60, 86, 'up'), (140, 86, 'up')];
const _modernServers = <Pip>[(118, 86, 'up'), (150, 86, 'up')];
const _ambo = (23.0, 74.0), _altarBook = (82.0, 57.0);

const Map<String, Map<String, Spot>> spots = {
  'TLM': {
    'foot': (
      p: (100, 84, 'up'),
      s: _kneelAtFoot,
      l: null,
      book: epistleBook,
      cap: 'Priest at the foot of the altar steps; servers kneel beside him.',
    ),
    'footKneel': (
      p: (100, 84, 'up'),
      s: _kneelAtFoot,
      l: null,
      book: epistleBook,
      cap: 'Priest kneels at the foot of the altar.',
    ),
    'center': (
      p: (100, 31, 'up'),
      s: _kneelBelow,
      l: null,
      book: epistleBook,
      cap: 'Priest at the middle of the altar.',
    ),
    'centerFacing': (
      p: (100, 31, 'down'),
      s: _kneelBelow,
      l: null,
      book: epistleBook,
      cap: 'Priest at the middle, turned toward the people.',
    ),
    'epistle': (
      p: (128, 31, 'up'),
      s: _kneelBelow,
      l: null,
      book: epistleBook,
      cap: 'Priest at the Epistle side (right).',
    ),
    'gospel': (
      p: (73, 31, 'up'),
      s: _kneelBelow,
      l: null,
      book: gospelBook,
      cap: 'Priest at the Gospel side (left).',
    ),
    'lavabo': (
      p: (156, 31, 'right'),
      s: [(182, 82, 'up'), (140, 86, 'up')],
      l: null,
      book: gospelBook,
      cap: 'At the Epistle corner, the server brings water from the credence table and pours it over the priest’s fingers.',
    ),
    'consecration': (
      p: (100, 31, 'up'),
      s: [(62, 61, 'up'), (138, 61, 'up')],
      l: null,
      book: gospelBook,
      cap: 'Servers kneel on the steps facing the altar and ring the bell.',
    ),
    'rail': (
      p: (100, 92, 'down'),
      s: [(68, 92, 'down')],
      l: null,
      book: gospelBook,
      cap: 'Priest at the altar rail; the server holds the paten.',
    ),
    'gospelSung': (
      p: (73, 31, 'left'),
      s: _kneelBelow,
      l: null,
      book: gospelBook,
      cap: 'The priest sings the Gospel at the Gospel side.',
    ),
  },
  'OF': {
    'proc': (
      p: (100, 92, 'up'),
      s: [(68, 82, 'up'), (132, 82, 'up')],
      l: null,
      book: null,
      cap: 'Procession to the altar.',
    ),
    'chair': (
      p: (176, 54, 'down'),
      s: _modernServers,
      l: null,
      book: null,
      cap: 'Priest at the chair.',
    ),
    'ambo': (
      p: (176, 54, 'down'),
      s: _modernServers,
      l: (23, 52, 'down'),
      book: _ambo,
      cap: 'A reader at the ambo; the priest sits at the chair.',
    ),
    'ambo-psalm': (
      p: (176, 54, 'down'),
      s: _modernServers,
      l: (23, 52, 'down'),
      book: _ambo,
      cap: 'The cantor leads the singing at the ambo; the priest sits at the chair.',
    ),
    'ambo-gospel': (
      p: (23, 52, 'down'),
      s: [(56, 40, 'left'), (56, 90, 'left')],
      l: null,
      book: _ambo,
      cap: 'Priest or deacon at the ambo; servers with candles either side.',
    ),
    'gifts': (
      p: (100, 84, 'down'),
      s: [(68, 84, 'down'), (132, 84, 'down')],
      l: null,
      book: _altarBook,
      cap: 'In front of the altar, the priest receives the gifts of bread and wine; the servers stand beside him.',
    ),
    'altar': (
      p: (100, 35, 'down'),
      s: _modernServers,
      l: null,
      book: _altarBook,
      cap: 'Priest at the altar, facing the people.',
    ),
    'altarElev': (
      p: (100, 35, 'down'),
      s: [(70, 84, 'up'), (130, 84, 'up')],
      l: null,
      book: _altarBook,
      cap: 'Priest elevates at the altar; servers kneel in front.',
    ),
    'lavabo': (
      p: (152, 62, 'right'),
      s: [(182, 76, 'left'), (118, 88, 'up')],
      l: null,
      book: _altarBook,
      cap: 'At the side of the altar, a server brings water from the credence table and pours it.',
    ),
    'communion': (
      p: (100, 84, 'down'),
      s: [(68, 84, 'down'), (132, 84, 'down')],
      l: null,
      book: _altarBook,
      cap: 'The priest gives Communion in front of the altar, with the servers beside him.',
    ),
  },
};

const _acolytes = <Pip>[(22, 86, 'right'), (178, 86, 'left')];

// Solemn High Mass where the deacon and subdeacon do not simply stand in line behind the priest.
const Map<String, Ministers> _solemn = {
  'foot': (
    d: (134, 84, 'up'),
    sd: (66, 84, 'up'),
    s: _acolytes,
    book: epistleBook,
    cap: 'Priest at the foot of the altar, the deacon on his right and the subdeacon on his left.',
  ),
  'footKneel': (
    d: (134, 84, 'up'),
    sd: (66, 84, 'up'),
    s: _acolytes,
    book: epistleBook,
    cap:
        'Priest kneels at the foot of the altar with the deacon and subdeacon.',
  ),
  'consecration': (
    d: (134, 61, 'up'),
    sd: (66, 61, 'up'),
    s: _acolytes,
    book: gospelBook,
    cap: 'The deacon and subdeacon kneel behind the priest on the steps.',
  ),
  'gospelSung': (
    d: (98, 86, 'left'),
    sd: (44, 86, 'right'),
    s: [(86, 54, 'down'), (136, 90, 'left')],
    book: (71, 86),
    cap: 'The deacon sings the Gospel facing the Gospel side; the subdeacon holds the book; the priest stands at the Epistle side.',
  ),
  'lavabo': (
    d: (134, 61, 'up'),
    sd: (100, 61, 'up'),
    s: [(182, 82, 'up'), (22, 86, 'right')],
    book: gospelBook,
    cap: 'At the Epistle corner, a server pours water over the priest’s fingers; the deacon and subdeacon stand behind him.',
  ),
  'rail': (
    d: (132, 92, 'down'),
    sd: (100, 31, 'up'),
    s: [(68, 92, 'down')],
    book: gospelBook,
    cap: 'Priest at the altar rail with the deacon; the subdeacon stays at the altar.',
  ),
};

// Where the priest stands at the Solemn sung Gospel: the Epistle side.
const Pip solemnGospelPriest = (128, 31, 'up');

/// The position [pos] in [form], or the form's first one if unknown.
Spot spotAt(String form, String pos) {
  final map = spots[form] ?? spots['OF']!;
  return map[pos] ?? map.values.first;
}

/// The deacon and subdeacon at [pos]; elsewhere they stand in line behind the priest.
Ministers ministersAt(String pos, Spot p) {
  final m = _solemn[pos];
  if (m != null) return m;
  final (px, py, _) = p.p;
  return (
    d: (px, py + 30, 'up'),
    sd: (px, py + 60, 'up'),
    s: _acolytes,
    book: p.book,
    cap: '${p.cap} The deacon and subdeacon stand in line behind him.',
  );
}

/// The caption for [pos] in [form]; [solemn] for Solemn High Mass.
String sanctuaryCaption(String form, String pos, {bool solemn = false}) {
  final p = spotAt(form, pos);
  return solemn && form == 'TLM' ? ministersAt(pos, p).cap : p.cap;
}
