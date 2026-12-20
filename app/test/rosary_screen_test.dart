// Rosary screen (R23): opens from the Library shelf data, steps forward and back, shows one prayer at a time.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/surface/slide_switch.dart';

void main() {
  testWidgets('Next walks the flow; Back returns', (t) async {
    t.view.physicalSize = const Size(
      824,
      1830,
    ); // a phone, so the sound panel fits as it does there
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final prayers = ContentPack.open('assets/packs/core.sqlite').prayers;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
        home: RosaryScreen(
          prayers: prayers,
          settings: Settings.memory(),
          day: DateTime(2026, 12, 15),
        ),
      ),
    );
    await t.pump();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pump();
    // Choose the Mysteries first (Jason 2026-12-16): pick Luminous, then Begin Rosary
    expect(find.text('Choose Mysteries and Prayers'), findsOneWidget);
    // the rosary can only start with Begin Rosary: no controls under the chooser (Jason 2026-12-16)
    expect(find.byTooltip('Next'), findsNothing);
    expect(find.byKey(const Key('select-rosary')), findsNothing);
    // the launch screen (Jason 2026-12-18): the rosary's opening on its side, ‹ › step through the rosaries
    expect(find.byKey(const Key('rosary-preset')), findsNothing);
    expect(find.byKey(const Key('rosary-next')), findsOneWidget);
    expect(find.byKey(const Key('rosary-expand')), findsOneWidget);
    expect(find.byKey(const Key('rosary-more-settings')), findsOneWidget);
    expect(find.byKey(const Key('voice-mode')), findsOneWidget);
    String shown() =>
        '${t.widget(find.byWidgetPredicate((w) => w is Image && '${w.key}'.contains('rosary-strip-'))).key}';
    final first = shown();
    await t.ensureVisible(find.byKey(const Key('rosary-next')));
    await t.tap(find.byKey(const Key('rosary-next')));
    await t.pump();
    expect(shown(), isNot(first));
    await t.tap(find.byKey(const Key('rosary-prev')));
    await t.pump();
    expect(shown(), first);
    // Closing prayers opens its own screen with a switch per optional prayer
    await t.ensureVisible(find.byKey(const Key('closing-prayers')));
    await t.tap(find.byKey(const Key('closing-prayers')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('closing-memorare')), findsOneWidget);
    await t.pageBack();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    // Opening prayers opens its own screen too (Jason 2026-12-17): four optional prayers and the intentions switch
    await t.ensureVisible(find.byKey(const Key('opening-prayers')));
    await t.tap(find.byKey(const Key('opening-prayers')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    for (final id in [
      'contrition',
      'veni',
      'pardon',
      'morning',
      'intentions',
    ]) {
      await t.scrollUntilVisible(find.byKey(Key('opening-$id')), 100);
      expect(find.byKey(Key('opening-$id')), findsOneWidget);
    }
    await t.pageBack();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(find.byKey(const Key('mysteries-luminous')));
    await t.tap(find.byKey(const Key('mysteries-luminous')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('begin-rosary')));
    await t.tap(find.byKey(const Key('begin-rosary')));
    await t.pump();
    expect(find.text('Choose Mysteries and Prayers'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byTooltip('Next'));
      await t.pump();
    }
    expect(find.text('Apostles’ Creed'), findsOneWidget);
    expect(find.text('THE LUMINOUS MYSTERIES'), findsOneWidget);
    // Rosary Settings opens as its own page from the top bar (Jason 2026-12-20); back returns
    await t.tap(find.byKey(const Key('rosary-sound')));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Rosary Settings'), findsOneWidget);
    expect(
      find.byKey(const Key('open-settings')),
      findsOneWidget,
    ); // the gear to the app's Settings
    expect(find.text('READING AND VOICE OPTIONS'), findsOneWidget);
    // the launch screen's AI Voice Mode, with a red line saying what the choice does (Jason 2026-12-20)
    expect(
      find.text('No AI voice reading, user advances prayers.'),
      findsOneWidget,
    );
    await t.tap(find.text('Leader'));
    await t.pump();
    expect(
      find.text('AI reader leads, user responds and advances prayers.'),
      findsOneWidget,
    );
    await t.tap(find.text('Full'));
    await t.pump();
    expect(
      find.text('AI reads all and auto advances prayers.'),
      findsOneWidget,
    );
    await t.tap(find.text('Off'));
    await t.pump();
    // the rosary is chosen on the launch screen now, not in this panel (Jason 2026-12-17)
    expect(find.byKey(const Key('rosary-preset')), findsNothing);
    // Jason's layout (2026-12-17): highlight switch, voice and its sample, the rosary's style and the mystery art
    for (final k in ['highlight-text', 'voice', 'voice-sample']) {
      expect(find.byKey(Key(k)), findsOneWidget);
    }
    await t.ensureVisible(find.byKey(const Key('mystery-art')));
    expect(find.byKey(const Key('sound-rosary-style')), findsOneWidget);
    await t.tap(find.byKey(const Key('highlight-text')));
    await t.pump();
    expect(
      (t.widget(find.byKey(const Key('highlight-text'))) as Switch).value,
      isFalse,
    );
    // "When the screen locks:" Pause, then Keep praying (Jason 2026-12-19)
    await t.ensureVisible(find.byKey(const Key('lock-choice')));
    expect(find.text('When the screen locks:'), findsOneWidget);
    expect(
      (t.widget(
        find.byKey(const Key('lock-choice')),
      ) as SlideSwitch<bool>).selected,
      isFalse,
    );
    await t.tap(find.text('Keep praying'));
    await t.pump();
    expect(
      (t.widget(
        find.byKey(const Key('lock-choice')),
      ) as SlideSwitch<bool>).selected,
      isTrue,
    );
    await t.pageBack();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Rosary Settings'), findsNothing);
    await t.tap(find.byTooltip('Back'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Sign of the Cross'), findsOneWidget);
  });
}
