// Rosary read-aloud (R23, Jason 2026-12-16): ℣/℟ split, phrase rests, the two reading modes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/data/rosary_sounds.dart';
import 'package:missal/domain/rosary/lead_response.dart';
import 'package:missal/features/rosary/rosary_reader.dart';
import 'package:missal/platform/loop_player.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/rosary_sound.dart';

const _ave = {'la': 'Sancta María', 'en': 'Holy Mary'};

class _FakeLoop implements LoopPlayer {
  bool playing = false;
  double lastVolume = 0;
  int playCalls = 0;

  @override
  Future<void> play(String asset, double volume) async {
    playing = true;
    lastVolume = volume;
    playCalls++;
  }

  @override
  Future<void> stop() async => playing = false;

  @override
  Future<void> dispose() async => playing = false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final hail = leadResponse(
    'Ave María, grátia plena. Sancta María, Mater Dei, ora pro nobis.',
    'Hail Mary, full of grace. Holy Mary, Mother of God, pray for us.',
    _ave,
  );

  test('Hail Mary splits into the leader part and the response', () {
    expect(hail.leadEn, 'Hail Mary, full of grace.');
    expect(hail.respEn, startsWith('Holy Mary'));
    expect(hail.respLa, startsWith('Sancta María'));
    expect(leadResponse('Credo', 'I believe', null).split, isFalse);
  });

  test(
    'Glory Be: the pack\'s own ℟ line is not read when you respond (B01)',
    () {
      final lines = [
        lineSplit('', 'Glória Patri.', 'Glory be to the Father.', null),
        lineSplit('℟', 'Sicut erat.', 'As it was in the beginning.', null),
      ];
      expect(spokenText(lines, leadOnly: true), 'Glory be to the Father.');
      expect(spokenText(lines, leadOnly: false), contains('As it was'));
    },
  );

  test('the pack\'s Hail Mary: only the ℣ part is read when you respond (Jason 21:31)', () {
    final ave = ContentPack.open('assets/packs/core.sqlite').prayers
        .firstWhere((p) => p.id == 'ave');
    final lines = [
      for (final l in ave.lines) lineSplit(l.who, l.la, l.en, _ave),
    ];
    final said = spokenText(lines, leadOnly: true);
    expect(said, startsWith('Hail Mary'));
    expect(said, isNot(contains('Holy Mary')));
  });

  for (final mode in ReadMode.values) {
    test('reading mode ${mode.name}', () async {
      final speech = StandInSpeech(msPerLetter: 0);
      final sound = RosarySound()
        ..mode = mode
        ..speed = 4;
      final r = RosaryReader(sound, speech: speech)..on = true;
      var moved = false;
      await r.read([
        (spokenText([hail], leadOnly: mode == ReadMode.lead), null),
      ], () => moved = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final said = speech.spoken.join(' ');
      expect(said.contains('Holy Mary'), mode == ReadMode.all);
      expect(moved, mode == ReadMode.all); // lead mode waits for you
      r.dispose();
    });
  }

  Map<String, String> say() =>
      (jsonDecode(
                File('assets/rosary/responses.json').readAsStringSync(),
              )['say']
              as Map)
          .cast<String, String>();

  test('"us" is swallowed by the engine, so the voice says "uh"; the screen keeps "us" (Jason 2026-12-19)', () async {
    final speech = StandInSpeech(msPerLetter: 0);
    final r = RosaryReader(RosarySound()..speed = 4, speech: speech)
      ..on = true
      ..respell = say();
    const shown =
        'Holy Mary, Mother of God, pray for us sinners, now and at the hour of our death.';
    await r.read([(shown, null)], () {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(speech.spoken.join(' '), contains('pray for uh sinners, now'));
    expect(
      shown,
      contains('pray for us sinners'),
    ); // the shown text is untouched
  });

  test('every prayer reads ". Amen" as ", Amen", speech only (Jason 2026-12-19)', () async {
    final speech = StandInSpeech(msPerLetter: 0);
    final r = RosaryReader(RosarySound()..speed = 4, speech: speech)
      ..on = true
      ..respell = say();
    const shown =
        'As it was in the beginning, is now, and ever shall be, world without end. Amen.';
    await r.read([(shown, null)], () {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(speech.spoken.join(' '), contains('world without end, Amen.'));
    expect(shown, contains('. Amen.')); // the shown text is untouched
  });

  test('true Mute silences voice and loops without stopping progression; suspend resumes cleanly (R23.18)', () async {
    await RosarySounds.load();
    final speech = StandInSpeech(msPerLetter: 0);
    final loops = <_FakeLoop>[];
    final sound = RosarySound()
      ..mode = ReadMode.all
      ..speed = 4;
    sound.on['music'] = true;
    final r = RosaryReader(
      sound,
      speech: speech,
      player: () {
        final l = _FakeLoop();
        loops.add(l);
        return l;
      },
    )..on = true;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final music = loops.first;
    expect(music.playing, isTrue);

    // True Mute: deadens speech and ambient loops, yet Full mode still progresses silently
    r.setMuted(true);
    expect(speech.volume, 0.0);
    expect(music.playing, isFalse);
    var moved = false;
    await r.read([('Amen.', null)], () => moved = true);
    expect(moved, isTrue);
    expect(speech.volume, 0.0);

    // Unmuting restores speech volume and restarts active ambient loops
    r.setMuted(false);
    expect(speech.volume, 1.0);
    expect(music.playing, isTrue);

    // Suspending (minimize / settings) stops loops without muting; resuming re-initializes them
    r.setSuspended(true);
    expect(r.muted, isFalse);
    expect(music.playing, isFalse);
    r.setSuspended(false);
    expect(music.playing, isTrue);

    // User mute stays respected even after suspend clears
    r.setMuted(true);
    r.setSuspended(true);
    r.setSuspended(false);
    expect(music.playing, isFalse);
    r.dispose();
  });

  test('muting and unmuting mid-prayer neither advances early nor restarts (R23.19)', () async {
    final speech = StandInSpeech(msPerLetter: 30);
    final sound = RosarySound()
      ..mode = ReadMode.all
      ..speed = 1;
    final r = RosaryReader(sound, speech: speech)..on = true;
    var moved = false;
    final reading = r.read([
      ('Hail Mary, full of grace, the Lord is with thee.', null),
    ], () => moved = true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(r.speaking, isTrue);
    r.setMuted(true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // Must still be speaking the same prayer (not advanced to the next prayer)
    expect(r.speaking, isTrue);
    expect(moved, isFalse);
    expect(speech.spoken.length, 1);
    r.setMuted(false);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // Must not have restarted the prayer from the beginning
    expect(speech.spoken.length, 1);
    expect(moved, isFalse);
    await reading;
    expect(moved, isTrue);
    r.dispose();
  });

  test('resumeWordOffset picks up at the next word cleanly on mute/unmute (R23.19)', () {
    const text = 'Hail Mary, full of grace.';
    // After "Hail" (0..4), resume at "Mary,"
    expect(
      text.substring(resumeWordOffset(text, 0, 4, 200, 1)),
      'Mary, full of grace.',
    );
    // After "Mary" (5..9, followed by ", "), skip punctuation and space to "full"
    expect(
      text.substring(resumeWordOffset(text, 0, 9, 400, 1)),
      'full of grace.',
    );
    // Fallback when no word callback fired yet: snaps to next word boundary after elapsed time
    final est = resumeWordOffset(text, 0, 0, 650, 1);
    expect(est, greaterThan(0));
    expect(text[est - 1], ' ');
  });

  test('Pause stops on the current word and Play resumes right on that word (R23.20)', () async {
    final speech = StandInSpeech(msPerLetter: 30);
    final sound = RosarySound()
      ..mode = ReadMode.all
      ..speed = 1;
    final r = RosaryReader(sound, speech: speech)..on = true;
    var moved = false;
    final first = r.read([
      ('Hail Mary, full of grace, the Lord is with thee.', null),
    ], () => moved = true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // Simulate TTS reporting word "full" (index 11..15) right before Pause
    speech.onWord?.call(11, 15);
    await r.pause();
    await first;
    expect(r.speaking, isFalse);
    expect(r.canResume, isTrue);
    expect(moved, isFalse);
    expect(r.word.value, (part: 0, start: 11, end: 15));

    // Resuming starts right on "full" instead of restarting from "Hail Mary"
    r.on = true;
    await r.resume();
    expect(speech.spoken.last, 'full of grace, the Lord is with thee.');
    expect(moved, isTrue);
    expect(r.canResume, isFalse);

    // Navigating away (cancel) clears any paused bookmark
    r.on = true;
    final second = r.read([('Glory be to the Father.', null)], () {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    speech.onWord?.call(6, 8);
    await r.pause();
    await second;
    expect(r.canResume, isTrue);
    await r.cancel();
    expect(r.canResume, isFalse);
    expect(r.word.value, isNull);
    r.dispose();
  });
}
