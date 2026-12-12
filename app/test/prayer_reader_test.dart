// The prayers read aloud: pieces and pauses, the English voices by name, two voices by ℟, and the
// six deck buttons (R7.7, R7.9, R7.10, task M20).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/english_speech.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/prayer_reader.dart';

final _english = EnglishSpeech.fromJson(
  jsonDecode(File('assets/packs/english_speech.json').readAsStringSync())
      as Map<String, dynamic>,
);

Line _line(String la, String en, {String who = ''}) =>
    Line(id: la, source: 't', who: who, voice: Voice.aloud, la: la, en: en);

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
      'Sicut erat in princípio, et nunc, et semper. Amen.',
      'As it was in the beginning, is now. Amen.',
      who: '℟',
    ),
  ],
);

/// Records what was said, and by which named voice.
class _Recorder extends StandInSpeech {
  _Recorder() : super(msPerLetter: 1);
  final said = <(String, String?)>[];

  @override
  Future<void> say(
    String text,
    String locale, {
    double pitch = 1,
    double speed = 1,
    String? voice,
  }) {
    said.add((text, voice));
    return super.say(text, locale, voice: voice);
  }
}

/// Holds each piece until [release]; records what was said.
class _Held implements PieceVoice {
  final said = <String>[];
  Completer<void>? _now;

  @override
  Future<void> say(SpokenPiece p) {
    said.add(p.text);
    return (_now = Completer<void>()).future;
  }

  void release() => _now?.complete();

  @override
  void prepare(SpokenPiece p) {}

  @override
  Future<void> stop() async {
    if (_now case final c? when !c.isCompleted) c.complete();
  }
}

EnglishPieceVoice _voice(Speech s, {String response = 'woman'}) =>
    EnglishPieceVoice(
      s,
      'en-US',
      _english.voice('man'),
      _english.voice(response),
    );

Future<void> _noWait(Duration _) async {}

void main() {
  test('one voice: sentences in order, the man by name, Amen joined', () async {
    final speech = _Recorder();
    final reader = PrayerReader(wait: _noWait);
    final lines = prayerLines(_glory, latin: false, twoVoices: false);
    await reader.load(_english.linePieces(lines), _voice(speech));
    await reader.play();
    expect(speech.said.map((s) => s.$1), [
      'Glory be to the Father, and to the Son, and to the Holy Spirit.',
      'As it was in the beginning, is now. Amen.',
    ]);
    expect(speech.said.map((s) => s.$2).toSet(), {'en-us-x-iom-local'});
    expect(reader.playing, isFalse);
    expect(reader.at, 0);
  });

  test('two voices: the ℟ line goes to the response voice (R7.9)', () async {
    final speech = _Recorder();
    final reader = PrayerReader(wait: _noWait);
    final lines = prayerLines(_glory, latin: false, twoVoices: true);
    await reader.load(_english.linePieces(lines), _voice(speech));
    await reader.play();
    expect(speech.said.map((s) => s.$2), [
      'en-us-x-iom-local',
      'en-us-x-tpf-local',
    ]);
  });

  test('a ℟ Amen is not joined to the prayer voice before it', () {
    final p = _english.linePieces([
      (text: 'Deliver us from evil.', response: false),
      (text: 'Amen.', response: true),
    ]);
    expect(p.map((x) => (x.text, x.response)), [
      ('Deliver us from evil.', false),
      ('Amen.', true),
    ]);
  });

  test(
    'the app waits its own pauses: sentence, line, none at the end',
    () async {
      final waits = <Duration>[];
      final reader = PrayerReader(wait: (d) async => waits.add(d));
      final lines = prayerLines(_glory, latin: false, twoVoices: false);
      await reader.load(_english.linePieces(lines), _voice(_Recorder()));
      await reader.play();
      expect(waits, [const Duration(milliseconds: 500)]);
      final p = _english.pieces(['One. Two.', 'Three.']);
      expect(p.map((x) => x.pause.inMilliseconds), [700, 500, 0]);
    },
  );

  test('Latin is cut at full stops only, never at commas', () {
    final lines = prayerLines(_glory, latin: true, twoVoices: false);
    expect(lines.first.text, startsWith('Glória Patri, et Fílio'));
    final p = _english.linePieces(lines);
    expect(p, hasLength(2));
  });

  test('blessed is respelled as two syllables, keeping its capital', () {
    expect(
      _english.respell('Blessed art thou, and blessed is the fruit.'),
      'Blessid art thou, and blessid is the fruit.',
    );
  });

  test('Stop keeps the place; Play goes on from that sentence', () async {
    final voice = _Held();
    final reader = PrayerReader(wait: _noWait);
    await reader.load(_english.pieces(['A. B. C.']), voice);
    unawaited(reader.play());
    await pumpEventQueue();
    voice.release();
    await pumpEventQueue();
    expect(reader.at, 1);
    await reader.stop();
    expect(reader.playing, isFalse);
    expect(reader.at, 1);
    unawaited(reader.play());
    await pumpEventQueue();
    expect(voice.said, ['A.', 'B.', 'B.']);
    await reader.stop();
  });

  test('the deck moves one sentence, to the start and to the end', () async {
    final reader = PrayerReader(wait: _noWait);
    await reader.load(_english.pieces(['A. B. C. D.']), _Held());
    await reader.forward();
    await reader.forward();
    expect(reader.at, 2);
    await reader.back();
    expect(reader.at, 1);
    await reader.toEnd();
    expect(reader.at, 3);
    await reader.forward();
    expect(reader.at, 3);
    await reader.toStart();
    expect(reader.at, 0);
    await reader.back();
    expect(reader.at, 0);
  });

  test('moving while playing plays on from the new sentence', () async {
    final voice = _Held();
    final reader = PrayerReader(wait: _noWait);
    await reader.load(_english.pieces(['A. B. C.']), voice);
    unawaited(reader.play());
    await pumpEventQueue();
    await reader.toEnd();
    await pumpEventQueue();
    expect(reader.playing, isTrue);
    expect(voice.said, ['A.', 'C.']);
    await reader.stop();
  });

  test('a failure stops the reading and is kept for the screen', () async {
    final reader = PrayerReader(wait: _noWait);
    await reader.load(_english.pieces(['A.']), _Failing());
    await reader.play();
    expect(reader.playing, isFalse);
    expect(reader.error, isA<StateError>());
  });
}

class _Failing extends _Held {
  @override
  Future<void> say(SpokenPiece p) async => throw StateError('no engine');
}
