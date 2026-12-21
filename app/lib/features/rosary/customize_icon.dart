// Custom icon-only Customize Rosary button (Jason 2026-12-21): combines icon-rosary.svg with a pencil on its right
// pointing down-left; placed in Rosary Settings and the large Choose Rosary window. R23.20.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class RosaryCustomizeButton extends StatelessWidget {
  const RosaryCustomizeButton({
    super.key,
    required this.onPressed,
    this.color,
    this.size = 26,
  });
  final VoidCallback onPressed;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? IconTheme.of(context).color ?? Colors.white;
    return IconButton(
      key: const Key('customize-rosary'),
      tooltip: 'Customize rosary',
      onPressed: onPressed,
      icon: SizedBox(
        width: size + 8,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: SvgPicture.asset(
                'assets/rosary/icons/icon-rosary.svg',
                width: size,
                height: size,
                colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
              ),
            ),
            // Pencil positioned to the right, pointing down-left toward the rosary
            Positioned(
              right: -1,
              top: 1,
              child: Icon(Icons.edit, size: size * 0.56, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
