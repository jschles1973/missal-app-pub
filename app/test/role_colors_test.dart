// Role colors are fixed: no style or season changes them (R5.12). Color = who.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/sanctuary/drawing.dart';

void main() {
  test('the light colors are Jason\'s picks (2026-12-06)', () {
    const want = {
      'L': 0xFF586E00,
      'S': 0xFF1D0BA8,
      '℟': 0xFF155E75,
      'D': 0xFF7A5C1E,
      'Sd': 0xFFAA7300,
      'P': 0xFFF10036,
      'Ch': 0xFF7B397B,
      'M': 0xFFA739A7,
    };
    for (final e in want.entries) {
      expect(
        RoleColors.of(e.key, Brightness.light),
        Color(e.value),
        reason: e.key,
      );
    }
  });

  test('every style, and every season, gives a speaker the same color', () {
    final light = [
      MissalTokens.light,
      MissalTokens.parchment,
      MissalTokens.season('violet'),
      MissalTokens.season('green'),
    ];
    final dark = [MissalTokens.dark, MissalTokens.nightChapel];
    for (final who in ['P', 'D', 'Sd', 'S', 'L', 'Ch', 'M', '℟']) {
      expect(light.map((t) => speakerColor(who, t)).toSet(), hasLength(1));
      expect(dark.map((t) => speakerColor(who, t)).toSet(), hasLength(1));
    }
  });
}
