// Rosary settings are kept between sessions (Jason 2026-12-17): the new opening prayers, intentions, highlight,
// voice and mystery art choices save and load like the rest.
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/state/rosary_sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('opening prayers, intentions, highlight, voice and mystery art survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final a = RosarySound();
    await a.load();
    expect(a.art, MysteryArt.card); // the default Jason liked
    expect(a.highlight, isTrue);
    a.update((s) {
      s.opening.add('contrition');
      s.intentions = true;
      s.highlight = false;
      s.voice = 'en-gb-x-gba-local';
      s.art = MysteryArt.page;
      s.voiceOn = true;
    });
    final b = RosarySound();
    await b.load();
    expect(b.opening, {'contrition'});
    expect(b.intentions, isTrue);
    expect(b.highlight, isFalse);
    expect(b.voice, 'en-gb-x-gba-local');
    expect(b.art, MysteryArt.page);
    expect(b.voiceOn, isTrue);
  });
}
