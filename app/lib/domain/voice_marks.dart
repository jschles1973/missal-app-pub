// Which lines of the modern Mass may be sung or said; the Mass screen marks them with
// both icons. Pure Dart. The source (Roman Missal 2011) is in README.md.

import 'model.dart';

/// Whether [l], in part [section] of the modern Mass, may be either sung or said.
bool saidOrSung(String section, Line l) {
  if (l.voice == Voice.silent) return false;
  if (section == 'Homily') return false;
  if (section == 'Preparation of the Gifts') {
    return l.en.startsWith('Pray, brethren');
  }
  return true;
}

/// Where the voice icons go, by row index; the rule is in README.md.
Map<int, String> voiceIcons(Map<int, (String, String)?> rows) {
  final out = <int, String>{};
  String? last, lastWho;
  for (final e in rows.entries) {
    final r = e.value;
    if (r == null) {
      last = lastWho = null;
      continue;
    }
    final (who, voice) = r;
    if (voice != last || (who == '℟' && lastWho != '℟')) out[e.key] = voice;
    last = voice;
    lastWho = who;
  }
  return out;
}

/// Rows whose ALL label shows: the first of a run of the people's lines in a part (Jason).
Set<int> allLabels(Map<int, String?> who) {
  final out = <int>{};
  String? last;
  for (final e in who.entries) {
    if (e.value == '℟' && last != '℟') out.add(e.key);
    last = e.value;
  }
  return out;
}

/// A speaker letter as a screen reader says it (R10.4).
String speakerName(String who) => switch (who) {
  'P' => 'Priest',
  'S' => 'Server',
  '℟' => 'All',
  'Ch' => 'Choir',
  'M' => 'Music',
  'D' => 'Deacon',
  'Sd' => 'Subdeacon',
  'L' => 'Reader',
  _ => who,
};

/// A voice as a screen reader says it (R10.4).
String voiceName(String voice) => switch (voice) {
  'silent' => 'said silently',
  'sung' => 'sung',
  'either' => 'said or sung',
  _ => 'said aloud',
};
