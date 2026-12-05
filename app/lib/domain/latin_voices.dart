// The six Latin voices made from the phone's Catalan, Spanish and Romanian voices (R20.5, R7.8).
// First release: pitch and speed only, through the phone's own speech settings (design §7.5).

/// One named Latin voice: its phone language and Jason's settings from the tuning page.
class LatinVoice {
  const LatinVoice(
    this.id,
    this.name,
    this.locale,
    this.male,
    this.hz,
    this.speed,
  );
  final String id, name, locale;
  final bool male;

  /// Target pitch and pace, as locked on the tuning page (2026-11-29).
  final double hz, speed;

  /// The phone's own pitch setting that brings its voice near [hz].
  double get pitch => (hz / _naturalHz[locale]!).clamp(0.25, 2.0);

  /// Respelling language code for latin_respelling.json.
  String get language => locale.substring(0, 2);

  /// The phone language it is made from, in English.
  String get languageName =>
      const {'ca': 'Catalan', 'es': 'Spanish', 'ro': 'Romanian'}[language]!;
}

// Median pitch of each language's female phone voice, measured from Jason's recordings.
const _naturalHz = {'ca-ES': 207.2, 'es-ES': 221.2, 'ro-RO': 243.8};

const latinVoices = [
  LatinVoice('cecilia', 'Cecilia', 'ca-ES', false, 200, 1.00),
  LatinVoice('gregory', 'Gregory', 'ca-ES', true, 135, 1.10),
  LatinVoice('agnes', 'Agnes', 'es-ES', false, 202, 1.06),
  LatinVoice('ambrose', 'Ambrose', 'es-ES', true, 106, 1.20),
  LatinVoice('clare', 'Clare', 'ro-RO', false, 181, 1.17),
  LatinVoice('jerome', 'Jerome', 'ro-RO', true, 145, 1.23),
];

/// The voice with [id], or Gregory, the default (R7.8).
LatinVoice latinVoice(String? id) =>
    latinVoices.firstWhere((v) => v.id == id, orElse: () => latinVoices[1]);
