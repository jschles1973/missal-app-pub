// The small side-view figure for the people's posture (R5.2), shown beside the sanctuary map.

import 'package:flutter/material.dart';

import '../../../domain/model.dart';

// Limbs as thick round strokes so they read as solid shapes at 30 px; the torso thicker (Jason).
const _limb =
    'fill="none" stroke="currentColor" stroke-width="3.6" '
    'stroke-linecap="round" stroke-linejoin="round"';
const _torso =
    'fill="none" stroke="currentColor" stroke-width="5.6" '
    'stroke-linecap="round"';
const _prop =
    'fill="none" stroke="currentColor" stroke-width="1.8" '
    'stroke-linecap="round" opacity=".45"';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Your posture as a small figure.
String postureSvg(Posture up, Color color) {
  final body = switch (up) {
    Posture.stand =>
      '<circle cx="15" cy="5" r="3.7" fill="currentColor"/>'
          '<path $_torso d="M15 11V19"/>'
          '<path $_limb d="M15 10.5V19.5M15 19.5V29.5H18.5M15 12.5l3.6 4.2 1.4-4"/>',
    Posture.sit =>
      '<path $_prop d="M6.5 11V30M6.5 22.5H19M17 22.5V30"/>'
          '<circle cx="11.5" cy="6.5" r="3.7" fill="currentColor"/>'
          '<path $_torso d="M11.5 12.5V19"/>'
          '<path $_limb d="M11.5 12V19.5H20V29H23M11.5 14l3.6 4.2 1.4-4"/>',
    Posture.kneel =>
      '<path $_prop d="M3 30.5H22M19.5 30.5V25"/>'
          '<circle cx="14" cy="5.5" r="3.7" fill="currentColor"/>'
          '<path $_torso d="M14 11.5V19"/>'
          '<path $_limb d="M14 11V19.5L15.5 27.5H5.5M14 13l3.6 4.2 1.4-4"/>',
    Posture.walk =>
      '<circle cx="14" cy="5" r="3.7" fill="currentColor"/>'
          '<path $_torso d="M14 11L13.6 18.5"/>'
          '<path $_limb d="M14 10.5L13.5 19M13.5 19L9.5 29.5M13.5 19'
          'L18.5 28.5H21M14 12.5l3.6 4.2 1.4-4"/>'
          '<circle cx="26" cy="13" r="3" fill="none" stroke="currentColor" '
          'stroke-width="1.6"/>'
          '<path d="M26 11.4v3.2M24.4 13h3.2" stroke="currentColor" '
          'stroke-width="1"/>',
  };
  // Satin, like the pips: a soft shadow, then the figure lit from the upper left (Jason).
  final hi = _hex(Color.lerp(color, Colors.white, 0.3)!);
  final lo = _hex(Color.lerp(color, Colors.black, 0.3)!);
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
      '<defs><linearGradient id="gloss" gradientUnits="userSpaceOnUse" '
      'x1="4" y1="2" x2="26" y2="30"><stop offset="0" stop-color="$hi"/>'
      '<stop offset="0.45" stop-color="${_hex(color)}"/>'
      '<stop offset="1" stop-color="$lo"/></linearGradient></defs>'
      '<g transform="translate(0.7 1.1)" opacity="0.28">'
      '${body.replaceAll('currentColor', '#000000')}</g>'
      '${body.replaceAll('currentColor', 'url(#gloss)')}</svg>';
}

String postureName(Posture up) => switch (up) {
  Posture.stand => 'Stand',
  Posture.sit => 'Sit',
  Posture.kneel => 'Kneel',
  Posture.walk => 'Communion',
};
