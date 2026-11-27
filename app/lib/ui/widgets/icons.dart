import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

// The margin icons of the style guide (§1, §6); `currentColor` becomes the color passed in.

const _head =
    '<path d="M4.6 21v-4.1C2.9 15.4 2 13.3 2 11 2 6.3 5.6 3 10 3c3.9 0 6.5 '
    '2.6 6.9 6l1.6 3.2c.2.4 0 .8-.4.8h-1.3v2.3c0 .9-.7 1.7-1.7 1.7H13V21z" '
    'fill="currentColor"/>';

const _bell =
    '<path d="M6 1.2c-1.8 0-2.9 1.4-2.9 3.2v2.2L2 8.5h8L8.9 6.6V4.4C8.9 2.6 '
    '7.8 1.2 6 1.2zM4.8 9.3a1.2 1.2 0 0 0 2.4 0z" fill="currentColor"/>';

const missalIcons = {
  'aloud':
      '<svg viewBox="0 0 24 24">$_head<path d="M19.6 9.6l2.6-1.5M20.2 12.6h3M19.6 '
      '15.6l2.6 1.5" stroke="currentColor" stroke-width="1.6" '
      'stroke-linecap="round" fill="none"/></svg>',
  // "Said silently": a head with a large X before the mouth, a little wider (Jason).
  'silent':
      '<svg viewBox="0 0 28 24">$_head<path d="M20.4 11.8l5.6 5.6M26 '
      '11.8l-5.6 5.6" stroke="currentColor" stroke-width="2" '
      'stroke-linecap="round" fill="none"/></svg>',
  'sung':
      '<svg viewBox="0 0 24 24"><path d="M8.5 5.6 20 3v12.6a2.7 2.2 0 1 '
      '1-1.8-2.1V7.4l-7.9 1.8v9.4A2.7 2.2 0 1 1 8.5 16.5z" '
      'fill="currentColor"/></svg>',
  'bell':
      '<svg viewBox="0 0 24 24"><path d="M12 2.5c-3.4 0-5.6 2.7-5.6 6.1v4.2l-2.1 '
      '3.7h15.4l-2.1-3.7V8.6c0-3.4-2.2-6.1-5.6-6.1zM9.8 18.2a2.2 2.2 0 0 0 '
      '4.4 0z" fill="currentColor"/></svg>',
  'bell3':
      '<svg viewBox="0 0 24 24"><g transform="translate(6 0)">$_bell</g>'
      '<g transform="translate(0 12)">$_bell</g>'
      '<g transform="translate(12 12)">$_bell</g></svg>',
};

/// One of [missalIcons], [size] square, in [color].
class MissalIcon extends StatelessWidget {
  const MissalIcon(
    this.name, {
    super.key,
    required this.size,
    required this.color,
  });

  final String name;
  final double size;
  final Color color;

  /// Width over height, from the icon's viewBox (most are square).
  static double aspect(String name) {
    final m = RegExp(r'viewBox="0 0 ([\d.]+) ([\d.]+)"')
        .firstMatch(missalIcons[name]!);
    return m == null ? 1 : double.parse(m[1]!) / double.parse(m[2]!);
  }

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    missalIcons[name]!,
    width: size * aspect(name),
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}
