// Shared section headers, part thumbnail tiles, and TBD placeholder for the Rosary Customization screen. R23.20.
import 'package:flutter/material.dart';

import '../../domain/rosary/rosary_custom.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';

/// Section heading with rubric label and optional right-aligned count/status.
Widget customHeading(BuildContext context, String title, [String? trailing]) {
  final t = context.tokens;
  return Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: t.textFont,
            fontSize: 13,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
            color: t.rubric,
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 12,
              color: t.muted,
            ),
          ),
      ],
    ),
  );
}

/// Grid of selectable part thumbnail tiles under a section heading.
Widget customPartSection(
  BuildContext context, {
  required String preset,
  required String title,
  required List<String> items,
  required String active,
  required ValueChanged<String> onPick,
  required String keyPrefix,
  bool showOrder = false,
}) {
  final n = items.length;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      customHeading(context, title, '$n option${n == 1 ? '' : 's'}'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (idx, id) in items.indexed)
            customPartTile(
              context,
              key: Key('custom-$keyPrefix-$id'),
              preset: preset,
              id: id,
              selected: showOrder ? true : id == active,
              badge: showOrder && items.length > 1 ? '#${idx + 1}' : null,
              onTap: () => onPick(id),
            ),
        ],
      ),
    ],
  );
}

/// One thumbnail card showing the actual exported WebP part artwork and its human-readable label.
Widget customPartTile(
  BuildContext context, {
  required Key key,
  required String preset,
  required String id,
  required bool selected,
  required VoidCallback onTap,
  String? badge,
}) {
  final t = context.tokens, m = context.material;
  return SizedBox(
    width: 108,
    child: Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: selected ? m.edge : Colors.transparent,
          width: 2,
        ),
      ),
      child: RaisedSurface(
        key: key,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 48,
                  child: Center(
                    child: Image.asset(
                      'assets/rosary/$preset/$id.webp',
                      height: 44,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  partDisplayName(id),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 12.5,
                    color: m.cardInk,
                  ),
                ),
              ],
            ),
            if (badge != null)
              Positioned(
                right: 0,
                top: 0,
                child: Text(
                  badge,
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: m.edge,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Grayed-out placeholder for future Rosary accessories (medals, pendants, charms).
Widget customAccessoriesPlaceholder(BuildContext context) {
  final t = context.tokens;
  return Opacity(
    opacity: 0.5,
    child: IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          customHeading(context, 'ACCESSORIES', 'TBD'),
          RaisedSurface(
            key: const Key('custom-accessories-tbd'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Medals, pendants & charms',
                    style: TextStyle(fontFamily: t.textFont, color: t.muted),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'TBD',
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontStyle: FontStyle.italic,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
