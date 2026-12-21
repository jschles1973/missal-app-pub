// Compact Rosary launch screen (R23.19, Jason 2026-12-21, Build 31): combined heading and all controls fit on a real
// phone screen without scrolling, even when both Begin Rosary and Continue Previous Rosary are shown.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/rosary_mysteries.dart';
import 'package:missal/domain/rosary/rosary_steps.dart';
import 'package:missal/features/rosary/rosary_launch.dart';
import 'package:missal/state/rosary_sound.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  testWidgets('RosaryLaunch fits on a 390x780 phone screen without scrolling', (
    t,
  ) async {
    t.view.physicalSize = const Size(780, 1560); // 390 x 780 logical phone
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final mysteries = await t.runAsync(RosaryMysteries.load);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
        home: Scaffold(
          appBar: AppBar(title: const Text('Rosary')),
          body: RosaryLaunch(
            mysteries: mysteries!,
            group: MysteryGroup.joyful,
            onPick: (_) {},
            preset: '18',
            onPreset: (_) {},
            dark: true,
            onOpening: () {},
            onClosing: () {},
            onBegin: () {},
            onContinue: () {},
            sound: RosarySound(),
            onSettings: () {},
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text('Choose Rosary and Reading Options'), findsOneWidget);
    expect(find.text('Choose the Rosary'), findsNothing);
    expect(find.text('Reading Options'), findsNothing);
    // Combined heading stays on one line
    final headingSize = t.getSize(
      find.text('Choose Rosary and Reading Options'),
    );
    expect(headingSize.height, lessThan(40));
    // Both launch buttons sit completely inside the 780 logical px phone screen with zero scrolling
    expect(
      t.getBottomLeft(find.byKey(const Key('begin-rosary'))).dy,
      lessThanOrEqualTo(780),
    );
    expect(
      t.getBottomLeft(find.byKey(const Key('continue-rosary'))).dy,
      lessThanOrEqualTo(780),
    );
  });
}
