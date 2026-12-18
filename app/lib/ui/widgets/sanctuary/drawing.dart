// Draws the fixed sanctuary plan and the people on it as SVG (R5.3, R5.10).
// Back wall, high altar, tabernacle, lamp and altar rail never move; the middle differs by form.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'positions.dart';

/// The map's frame in map units.
const double mapWidth = 200, mapHeight = 128;

const double _r = 15;

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

String _n(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

/// Each speaker's bead color, one source for the diagram and the Mass text (R5.11, R5.12).
Color speakerColor(String who, MissalTokens t) =>
    RoleColors.of(who, t.brightness);

/// The bead's frame for the text: the bead, its ring and its shadow.
const double speakerBeadWidth = 34, speakerBeadHeight = 35;

/// One person: a satin bead with its letter centred and a white arrow for the way they face (Jason).
String _pip(Pip at, String label, Color fill, Color ring) {
  final (x, y, face) = at;
  final dir = switch (face) {
    'up' => (0.0, -1.0),
    'down' => (0.0, 1.0),
    'left' => (-1.0, 0.0),
    'right' => (1.0, 0.0),
    _ => null,
  };
  var arrow = '';
  if (dir != null) {
    final (dx, dy) = dir;
    final base = dx != 0 ? 8.6 : 6.4, tip = dx != 0 ? 13.9 : 12.8;
    final bx = x + dx * base, by = y + dy * base;
    final px = -dy * 4.8, py = dx * 4.8;
    arrow =
        '<path d="M${_n(bx + px)} ${_n(by + py)}L${_n(x + dx * tip)} '
        '${_n(y + dy * tip)}L${_n(bx - px)} ${_n(by - py)}Z" fill="#ffffff"/>';
  }
  final size = label.length > 1 ? 10.5 : 13.0;
  final id = 'bead${_n(x)}_${_n(y)}'.replaceAll('.', 'p');
  return '${_bead(id, x, y, _r, fill, ring)}$arrow'
      '<text x="${_n(x)}" y="${_n(y + size * 0.36)}" text-anchor="middle" '
      'font-size="${_n(size)}" font-weight="700" fill="#ffffff" '
      'font-family="Source Sans 3">$label</text>';
}

/// A raised bead with a satin (not glossy) finish: soft shadow, lit from the upper left (Jason).
String _bead(String id, double x, double y, double r, Color fill, Color ring) {
  final hi = Color.lerp(fill, Colors.white, 0.22)!;
  final lo = Color.lerp(fill, Colors.black, 0.28)!;
  return '<defs><radialGradient id="$id" cx="0.4" cy="0.35" r="0.7">'
      '<stop offset="0" stop-color="${_hex(hi)}"/>'
      '<stop offset="0.55" stop-color="${_hex(fill)}"/>'
      '<stop offset="1" stop-color="${_hex(lo)}"/></radialGradient></defs>'
      '<circle cx="${_n(x + 0.8)}" cy="${_n(y + 1.6)}" r="${_n(r + 0.6)}" '
      'fill="#000000" fill-opacity="0.3"/>'
      '<circle cx="${_n(x)}" cy="${_n(y)}" r="${_n(r)}" fill="url(#$id)" '
      'stroke="${_hex(ring)}" stroke-width="1.5"/>'
      '<ellipse cx="${_n(x - r * 0.3)}" cy="${_n(y - r * 0.5)}" '
      'rx="${_n(r * 0.5)}" ry="${_n(r * 0.3)}" fill="#ffffff" '
      'fill-opacity="0.16"/>';
}

String _box(double x, double y, double w, double h, String style) =>
    '<rect x="${_n(x)}" y="${_n(y)}" width="${_n(w)}" height="${_n(h)}" $style/>';

/// The parts every view shares: back wall, high altar with tabernacle and cross, lamp, rail.
String _anchors(MissalTokens t) {
  final ink = _hex(t.muted), fill = _hex(t.line), paper = _hex(t.chrome);
  return '<path d="M4 2.5H196" stroke="$ink" stroke-width="2"/>'
      '${_box(60, 6, 81, 18, 'rx="2" fill="$fill" stroke="$ink" stroke-width="1.2"')}'
      '${_box(93, 7.5, 15, 15, 'rx="1" fill="$paper" stroke="$ink" stroke-width="1"')}'
      '<path d="M100.5 10v10M97 13.5h7" stroke="$ink" stroke-width="1.4"/>'
      '<circle cx="46" cy="14" r="4.5" fill="${_hex(t.rubric)}" opacity=".18"/>'
      '<circle cx="46" cy="14" r="2" fill="${_hex(t.rubric)}"/>'
      '<path d="M4 108H88M112 108H196" stroke="$ink" stroke-width="2.2"/>';
}

/// The credence table with its cruets and bowl, top edge at [y].
String _credence(String ink, double y) =>
    '${_box(170, y, 25, 10, 'rx="1.5" fill="none" stroke="$ink" stroke-width="1.1"')}'
    '<circle cx="176" cy="${_n(y + 5)}" r="1.6" fill="none" stroke="$ink" stroke-width=".6"/>'
    '<circle cx="181" cy="${_n(y + 5)}" r="1.6" fill="none" stroke="$ink" stroke-width=".6"/>'
    '<ellipse cx="188" cy="${_n(y + 5)}" rx="3.3" ry="2.3" fill="none" stroke="$ink" stroke-width=".6"/>';

/// The Latin Mass middle: three deep steps below the high altar, and the altar cards.
String _latinMiddle(MissalTokens t) {
  final ink = _hex(t.muted), paper = _hex(t.chrome);
  final band =
      'fill="${_hex(Color.alphaBlend(t.line.withValues(alpha: 0.55), t.diagramBg))}" '
      'stroke="$ink" stroke-width=".7"';
  return '${_box(56, 24, 89, 14.5, band)}${_box(48, 38.5, 105, 14.5, band)}'
      '${_box(40, 53, 121, 14.5, band)}'
      '${_box(63, 19, 8, 3.5, 'fill="$paper" stroke="$ink" stroke-width=".5"')}'
      '${_box(130, 19, 8, 3.5, 'fill="$paper" stroke="$ink" stroke-width=".5"')}'
      '${_credence(ink, 56)}';
}

/// The modern Mass middle: the forward altar with its cross, the ambo and the chair.
String _modernMiddle(MissalTokens t) {
  final ink = _hex(t.muted),
      line = 'fill="none" stroke="$ink" stroke-width="1.1"';
  return '${_box(64, 50, 72, 15, 'rx="2" fill="${_hex(t.line)}" stroke="$ink" stroke-width="1.2"')}'
      '<path d="M100 52.5v10M96.5 56h7" stroke="$ink" stroke-width="1.4"/>'
      '${_box(9, 68, 29, 12, 'rx="2" $line')}${_box(158, 28, 35, 12, 'rx="2" $line')}'
      '${_credence(ink, 90)}';
}

String _book(MissalTokens t, (double, double) at) {
  final (x, y) = at;
  return '${_box(x - 5, y - 3.5, 10, 7, 'rx=".8" fill="${_hex(t.accent)}"')}'
      '<path d="M${_n(x)} ${_n(y - 3.5)}v7" stroke="${_hex(t.chrome)}" stroke-width=".7"/>';
}

/// The sanctuary seen from above, high altar at the top (R5.3); [solemn] adds the deacon and subdeacon (R3.12).
String sanctuarySvg(
  MissalTokens t,
  String form,
  String pos, {
  bool gospelSide = false,
  bool solemn = false,
}) {
  final tlm = form == 'TLM';
  final p = spotAt(form, pos);
  final m = solemn && tlm ? ministersAt(pos, p) : null;
  var book = m?.book ?? p.book;
  // The Latin Mass Missal is on the Gospel side from the Gospel to the Communion verse.
  if (tlm && (book == epistleBook || book == gospelBook)) {
    book = gospelSide ? gospelBook : epistleBook;
  }
  final out = StringBuffer(_anchors(t))
    ..write(tlm ? _latinMiddle(t) : _modernMiddle(t));
  if (book != null) out.write(_book(t, book));
  for (final s in m?.s ?? p.s) {
    out.write(_pip(s, 'S', speakerColor('S', t), t.chrome));
  }
  if (m != null) {
    out.write(_pip(m.sd, 'Sd', speakerColor('Sd', t), t.chrome));
    out.write(_pip(m.d, 'D', speakerColor('D', t), t.chrome));
  }
  if (p.l case final l?) {
    // The cantor's bead shows one letter C, not Ch (Jason); its color still comes from 'Ch'.
    final amboPsalm = pos == 'ambo-psalm';
    out.write(
      _pip(
        l,
        amboPsalm ? 'C' : 'L',
        speakerColor(amboPsalm ? 'Ch' : 'L', t),
        t.chrome,
      ),
    );
  }
  final priest = m != null && pos == 'gospelSung' ? solemnGospelPriest : p.p;
  out.write(_pip(priest, 'P', speakerColor('P', t), t.chrome));
  return '<svg xmlns="http://www.w3.org/2000/svg" '
      'viewBox="0 0 ${_n(mapWidth)} ${_n(mapHeight)}">$out</svg>';
}

/// A speaker's bead for the text: the diagram's bead and letter, without the facing arrow.
String speakerBeadSvg(String who, MissalTokens t) {
  // The cantor's bead shows one letter C, not Ch (Jason); the code keeps 'Ch'.
  final shown = who == 'Ch' ? 'C' : who;
  final size = shown.length > 1 ? 10.5 : 13.0;
  const c = 16.5;
  return '<svg xmlns="http://www.w3.org/2000/svg" '
      'viewBox="0 0 ${_n(speakerBeadWidth)} ${_n(speakerBeadHeight)}">'
      '${_bead('speaker$who', c, c, _r, speakerColor(who, t), t.chrome)}'
      '${who == 'M' ? _note : _letter(shown, c, size)}</svg>';
}

// Music's bead shows a note instead of a letter (R5.12).
const _note =
    '<g transform="translate(5.5 5.3) scale(0.92)"><path d="M8.5 5.6 20 3v12.6a2.7 2.2 0 1 1-1.8-2.1V7.4l-7.9 1.8v9.4A2.7 2.2 0 1 1 8.5 16.5z" fill="#ffffff"/></g>';

String _letter(String who, double c, double size) =>
    '<text x="$c" y="${_n(c + size * 0.36)}" text-anchor="middle" '
    'font-size="${_n(size)}" font-weight="700" fill="#ffffff" '
    'font-family="Source Sans 3">${who == '℟' ? 'R' : who}</text>'
    '${who == '℟' ? _response(c) : ''}';

// The missal's response sign: an R with a stroke through its leg (the fonts have no ℟).
String _response(double c) =>
    '<path d="M${_n(c + 0.2)} ${_n(c + 5.4)}L${_n(c + 5.4)} ${_n(c + 1.2)}" '
    'stroke="#ffffff" stroke-width="1.4" stroke-linecap="round"/>';
