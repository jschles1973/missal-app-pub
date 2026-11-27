// The splash's maker's line: FROM, the Quinidore Labs sun mark, QUINIDORE LABS (R16.2).
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/tokens.dart';

/// One centered row, sized in points of the 540-wide splash design ([unit]).
class MakerLine extends StatelessWidget {
  const MakerLine({super.key, required this.unit});

  final double unit;

  @override
  Widget build(BuildContext context) {
    final u = unit;
    return Row(
      key: const Key('splash-maker'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'FROM',
          style: TextStyle(
            fontFamily: 'Source Sans 3',
            fontSize: 18 * u,
            letterSpacing: 4 * u,
            color: SplashColors.word.withValues(alpha: .75),
          ),
        ),
        SizedBox(width: 16 * u),
        SvgPicture.asset(
          'assets/splash/quinidore-mark.svg',
          width: 60 * u,
          height: 60 * u,
        ),
        SizedBox(width: 16 * u),
        Text(
          'QUINIDORE LABS',
          style: TextStyle(
            fontFamily: 'EB Garamond',
            fontSize: 25 * u,
            fontWeight: FontWeight.w500,
            letterSpacing: 4.8 * u,
            color: SplashColors.word,
          ),
        ),
      ],
    );
  }
}
