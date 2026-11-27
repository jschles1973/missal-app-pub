// WCAG 2.1 AA contrast check for every text color on every background it
// can sit on, in both themes (R10.1).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/season_motif.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';

double _channel(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  materialContrast();
  test('contrast helper matches known values', () {
    expect(
      contrast(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 0.01),
    );
    expect(
      contrast(const Color(0xFF777777), const Color(0xFFFFFFFF)),
      closeTo(4.48, 0.01),
    );
  });

  for (final (name, t) in [
    ('Linen', MissalTokens.light),
    ('Vespers', MissalTokens.dark),
    ('Parchment', MissalTokens.parchment),
    ('Night Chapel', MissalTokens.nightChapel),
    for (final c in ['green', 'violet', 'red', 'rose', 'white', 'black'])
      ('Season $c', MissalTokens.season(c)),
  ]) {
    group('$name theme', () {
      final text = {
        'ink': t.ink,
        'rubric': t.rubric,
        'silent': t.silent,
        'accent': t.accent,
        'muted': t.muted,
        'people': t.people,
      };
      final backgrounds = {
        'paper': t.paper,
        'highlight': t.highlight,
        'chrome': t.chrome,
      };
      for (final fg in text.entries) {
        for (final bg in backgrounds.entries) {
          test('${fg.key} on ${bg.key} is at least 4.5:1', () {
            final ratio = contrast(fg.value, bg.value);
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason: '${fg.key} on ${bg.key}: ${ratio.toStringAsFixed(2)}:1',
            );
          });
        }
      }
    });
  }
}

/// R22.9: text on every raised surface of every theme and day color (task 10.2).
void materialContrast() {
  const days = ['green', 'violet', 'red', 'rose', 'white', 'black'];
  for (final (name, m) in [
    ('Linen', ThemeMaterial.linen),
    ('Night Chapel', ThemeMaterial.nightChapel),
    ('Vespers', ThemeMaterial.vespers),
    for (final d in days) ...[
      ('Parchment $d', ThemeMaterial.parchment(d)),
      ('Season $d', ThemeMaterial.season(d, SeasonMotif.olive)),
    ],
  ]) {
    final pairs = {
      'card ink': (m.cardInk, [m.cardHi, m.cardLo]),
      'card muted': (m.cardMuted, [m.cardHi, m.cardLo]),
      'chip ink': (m.chipInk, [m.chipBg]),
      'switch ink': (m.controlInk, [m.controlHi, m.controlLo]),
      'selected ink': (m.activeInk, [m.activeHi, m.activeLo]),
      'button ink': (m.actionInk, [m.actionHi, m.actionLo]),
    };
    for (final MapEntry(key: what, value: (fg, bgs)) in pairs.entries) {
      for (final bg in bgs) {
        test('$name: $what is at least 4.5:1', () {
          final ratio = contrast(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: ratio.toStringAsFixed(2),
          );
        });
      }
    }
  }
}
