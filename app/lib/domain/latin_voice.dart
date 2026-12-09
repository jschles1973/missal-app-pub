// The app's eight Latin voices (R20.2) from voices.json, and how a Latin sentence is handed to
// each engine: plain spelling for Kokoro's word list, sound codes for Piper (R20.3, task M20).

/// Which sherpa-onnx model family reads the voice.
enum VoiceEngineKind { kokoro, piper }

/// One shipped voice and the settings Jason tuned it with.
class LatinVoice {
  const LatinVoice({
    required this.id,
    required this.name,
    required this.kind,
    required this.engine,
    required this.model,
    required this.sid,
    required this.sampleRate,
    this.speed = 1,
    this.pitch = 1,
    this.lowShelf = 0,
    this.highShelf = 0,
    this.lengthScale = 1,
  });

  factory LatinVoice.fromJson(Map<String, dynamic> j) => LatinVoice(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: j['kind'] as String,
    engine: VoiceEngineKind.values.byName(j['engine'] as String),
    model: j['model'] as String,
    sid: j['sid'] as int,
    sampleRate: j['sample_rate'] as int,
    speed: (j['speed'] as num?)?.toDouble() ?? 1,
    pitch: (j['pitch'] as num?)?.toDouble() ?? 1,
    lowShelf: (j['low_shelf'] as num?)?.toDouble() ?? 0,
    highShelf: (j['high_shelf'] as num?)?.toDouble() ?? 0,
    lengthScale: (j['length_scale'] as num?)?.toDouble() ?? 1,
  );

  final String id, name, kind, model;
  final VoiceEngineKind engine;
  final int sid, sampleRate;

  /// Pitch is a play-rate change: spoken at speed / pitch, played at pitch x the rate (George).
  final double speed, pitch, lowShelf, highShelf, lengthScale;

  /// The engine speed for the user's [userSpeed].
  double engineSpeed(double userSpeed) => speed / pitch * userSpeed;
}

/// The voices and the app's pauses, from voices.json.
class LatinVoices {
  LatinVoices(this.voices, this.sentencePause, this.linePause);

  factory LatinVoices.fromJson(Map<String, dynamic> j) {
    final p = j['pauses_ms'] as Map<String, dynamic>;
    return LatinVoices(
      [
        for (final v in j['voices'] as List<dynamic>)
          LatinVoice.fromJson(v as Map<String, dynamic>),
      ],
      Duration(milliseconds: p['sentence'] as int),
      Duration(milliseconds: p['line'] as int),
    );
  }

  final List<LatinVoice> voices;
  final Duration sentencePause, linePause;

  /// The voice with [id], else [fallback]'s, else the first.
  LatinVoice byId(String? id, {String fallback = 'george'}) =>
      voices.firstWhere((v) => v.id == id, orElse: () => byIdOrFirst(fallback));

  LatinVoice byIdOrFirst(String id) =>
      voices.firstWhere((v) => v.id == id, orElse: () => voices.first);
}

/// The user's speed and reverb for one voice (R7.8).
typedef VoiceTuning = ({double speed, double reverb});

const plainTuning = (speed: 1.0, reverb: 0.0);

/// Default prayer and response voices (R7.8).
const defaultPrayerVoice = 'george', defaultResponseVoice = 'dora';

final latinWord = RegExp(r'[\p{L}\p{M}]+', unicode: true);

const _plain = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i', //
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ý': 'y',
  'ǽ': 'ae', 'æ': 'ae', 'œ': 'oe', 'ë': 'e', 'ï': 'i', 'ü': 'u',
};

/// [text] as Kokoro's Latin word list spells it: no accents, ae and oe for the ligatures.
String plainLatin(String text) =>
    text.toLowerCase().split('').map((c) => _plain[c] ?? c).join();

/// [text] as the Kokoro voices were given it on the Beelink: capitals kept, accents and ligatures not.
String kokoroText(String text) => text.split('').map((c) {
  final lower = c.toLowerCase(), plain = _plain[lower];
  if (plain == null) return c;
  return c == lower ? plain : plain[0].toUpperCase() + plain.substring(1);
}).join();

/// [text]'s sound codes for a Piper voice, cut after each full stop and comma as on the Beelink.
List<List<int>> piperCodes(
  String text,
  Map<String, String> sounds,
  Set<int> known,
) {
  final ipa = text.replaceAllMapped(latinWord, (m) {
    final w = m.group(0)!;
    return sounds[w.toLowerCase()] ?? w;
  });
  return [
    for (final s in ipa.split(RegExp(r'(?<=[.,])\s+')))
      if (s.isNotEmpty) s.runes.where(known.contains).toList(),
  ].where((s) => s.isNotEmpty).toList();
}

/// Words of [text] that neither word list has: the engines would skip them silently.
List<String> missingWords(
  String text,
  Set<String> kokoroWords,
  Map<String, String> sounds,
) => [
  for (final m in latinWord.allMatches(text))
    if (!kokoroWords.contains(plainLatin(m.group(0)!)) ||
        !sounds.containsKey(m.group(0)!.toLowerCase()))
      m.group(0)!,
];
