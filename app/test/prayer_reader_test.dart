// The prayers read aloud: the six voices, sentence order, Latin respelled, second tap stops,
// English voice by name with the app's pauses (R7.7, R7.8, R7.10, R20.5, task 12.1).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/english_speech.dart';
import 'package:missal/domain/latin_respelling.dart';
import 'package:missal/domain/latin_voices.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/prayer_reader.dart';

final _rules = RespellingRules.fromJson(
  jsonDecode(File('assets/packs/latin_respelling.json').readAsStringSync())
      as Map<String, dynamic>,
);

final _english = EnglishSpeech.fromJson(
  jsonDecode(File('assets/packs/english_speech.json').readAsStringSync())
      as Map<String, dynamic>,
);

Line _line(String la, String en) =>
    Line(id: la, source: 't', who: '', voice: Voice.aloud, la: la, en: en);

final _glory = Prayer(
  id: 'glory',
  group: 'Basic prayers',
  en: 'Glory Be',
  la: 'Gloria Patri',
  note: null,
  source: 't',
  checked: true,
  lines: [
    _line(
      'Glória Patri, et Fílio, et Spirítui Sancto.',
      'Glory be to the Father, and to the Son, and to the Holy Spirit.',
    ),
    _line(
      'Sicut erat in princípio: et nunc et semper.',
      'As it was in the beginning: is now.',
    ),
  ],
);

/// Records what the reader asked for: text, locale, pitch and speed.
class _Recorder extends StandInSpeech {
  _Recorder() : super(msPerLetter: 1);
  final calls = <(String, String, double, double)>[];
  final voices = <String?>[];

  @override
  Future<void> say(
    String text,
    String locale, {
    double pitch = 1,
    double speed = 1,
    String? voice,
  }) {
    calls.add((text, locale, pitch, speed));
    voices.add(voice);
    return super.say(text, locale, pitch: pitch, speed: speed);
  }
}

void main() {
  test('Gregory is the default and an unknown voice falls back to him', () {
    expect(latinVoice(null).name, 'Gregory');
    expect(latinVoice('nobody').name, 'Gregory');
    expect(latinVoices.map((v) => v.name), [
      'Cecilia',
      'Gregory',
      'Agnes',
      'Ambrose',
      'Clare',
      'Jerome',
    ]);
  });

  test('men are lowered well below the phone voice and women stay near it', () {
    for (final v in latinVoices) {
      expect(v.male ? v.pitch < 0.75 : v.pitch > 0.7, isTrue, reason: v.name);
    }
    expect(latinVoice('gregory').pitch, closeTo(135 / 207.2, 0.001));
  });

  test('sentences split at stops, colons and semicolons, not commas', () {
    expect(sentences('Sicut erat in princípio: et nunc, et semper. Amen.'), [
      'Sicut erat in princípio:',
      'et nunc, et semper.',
      'Amen.',
    ]);
  });

  test('English plays each sentence with the named voice, not cut at colons or commas', () async {
    final speech = _Recorder();
    final reader = PrayerReader(speech, _rules, _english, wait: _noWait);
    await reader.toggle(_glory, PrayerLanguage.english, latinVoice(null));
    expect(speech.calls.map((c) => c.$1), [
      'Glory be to the Father, and to the Son, and to the Holy Spirit.',
      'As it was in the beginning: is now.',
    ]);
    expect(speech.calls.every((c) => c.$2 == 'en-US' && c.$3 == 1), isTrue);
    expect(speech.voices.toSet(), {'en-us-x-iom-local'});
    expect(reader.playing, isNull);
  });

  test(
    'the app waits its own pauses: sentence, line, none at the end',
    () async {
      final waits = <Duration>[];
      final reader = PrayerReader(
        _Recorder(),
        _rules,
        _english,
        wait: (d) async => waits.add(d),
      );
      await reader.toggle(_glory, PrayerLanguage.english, latinVoice(null));
      expect(waits, [const Duration(milliseconds: 500)]);
      final p = _english.pieces(['One. Two.', 'Three.']);
      expect(p.map((x) => x.pause.inMilliseconds), [700, 500, 0]);
    },
  );

  test('a lone Amen joins the sentence before it, with no pause', () {
    final p = _english.pieces(['Deliver us from evil. Amen.']);
    expect(p.map((x) => x.text), ['Deliver us from evil. Amen.']);
  });

  test('blessed is respelled as two syllables, keeping its capital', () {
    expect(
      _english.respell('Blessed art thou, and blessed is the fruit.'),
      'Blessid art thou, and blessid is the fruit.',
    );
  });

  test(
    'the woman voice is chosen by id; an unknown id gives the man',
    () async {
      final speech = _Recorder();
      await PrayerReader(speech, _rules, _english, wait: _noWait).toggle(
        _glory,
        PrayerLanguage.english,
        latinVoice(null),
        englishVoice: _english.voice('woman'),
      );
      expect(speech.voices.first, 'en-us-x-tpf-local');
      expect(_english.voice('nobody').id, 'man');
    },
  );

  test(
    'Latin is respelled for the chosen voice and uses its settings',
    () async {
      final speech = _Recorder();
      final voice = latinVoice('agnes');
      await PrayerReader(
        speech,
        _rules,
        _english,
      ).toggle(_glory, PrayerLanguage.latin, voice);
      expect(
        speech.calls.first.$1,
        'Glòria Patri, et Fìlio, et Spirìtui Sancto.',
      );
      expect(speech.calls.first.$2, 'es-ES');
      expect(speech.calls.first.$3, voice.pitch);
      expect(speech.calls.first.$4, voice.speed);
    },
  );

  test('a second tap stops and nothing more is spoken', () async {
    final speech = StandInSpeech(msPerLetter: 20);
    final reader = PrayerReader(speech, _rules, _english, wait: _noWait);
    final playing = reader.toggle(
      _glory,
      PrayerLanguage.english,
      latinVoice(null),
    );
    expect(reader.playing, PrayerLanguage.english);
    await reader.toggle(_glory, PrayerLanguage.english, latinVoice(null));
    await playing;
    expect(reader.playing, isNull);
    expect(speech.spoken, hasLength(1));
  });

  test('tapping the other language switches to it', () async {
    final speech = StandInSpeech(msPerLetter: 20);
    final reader = PrayerReader(speech, _rules, _english, wait: _noWait);
    final english = reader.toggle(
      _glory,
      PrayerLanguage.english,
      latinVoice(null),
    );
    final latin = reader.toggle(_glory, PrayerLanguage.latin, latinVoice(null));
    expect(reader.playing, PrayerLanguage.latin);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await reader.stop();
    await Future.wait([english, latin]);
    expect(speech.spoken.first, startsWith('Glory'));
    expect(speech.spoken[1], startsWith('Glòria'));
  });
}

Future<void> _noWait(Duration _) async {}
