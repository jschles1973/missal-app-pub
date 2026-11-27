// The Mass screen's choice options wear the theme's material (Jason, 2026-11-27).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/surface/raised.dart';

void main() {
  testWidgets(
    'A choice option takes the control face, or the active color when picked',
    (tester) async {
      final m = ThemeMaterial.vespers;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [m, MissalTokens.light]),
          home: Scaffold(
            body: Row(
              children: [
                OptionChip(label: 'John', selected: true, onTap: () {}),
                OptionChip(label: 'Luke', selected: false, onTap: () {}),
              ],
            ),
          ),
        ),
      );
      expect(tester.widget<Text>(find.text('John')).style!.color, m.activeInk);
      expect(tester.widget<Text>(find.text('Luke')).style!.color, m.controlInk);
      expect(
        find.ancestor(
          of: find.text('Luke'),
          matching: find.byType(ControlFace),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.text('John'),
          matching: find.byType(ControlFace),
        ),
        findsNothing,
      );
    },
  );
}
