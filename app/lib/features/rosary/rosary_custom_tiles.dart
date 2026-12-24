// Shared section headers, part thumbnail tiles with 4x press-and-hold borderless loupe, and TBD placeholder. R23.20.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/rosary/rosary_custom.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import 'customize_icon.dart';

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

/// Horizontally scrollable row with side-scroll buttons (for Crucifix and Centerpiece, Jason 2026-12-21).
class CustomPartCarousel extends StatefulWidget {
  const CustomPartCarousel({
    super.key,
    required this.preset,
    required this.title,
    required this.items,
    required this.active,
    required this.onPick,
    required this.keyPrefix,
  });
  final String preset, title, active, keyPrefix;
  final List<String> items;
  final ValueChanged<String> onPick;

  @override
  State<CustomPartCarousel> createState() => _CustomPartCarouselState();
}

class _CustomPartCarouselState extends State<CustomPartCarousel> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _step(double delta) {
    if (!_scroll.hasClients) return;
    final target = (_scroll.offset + delta).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final n = widget.items.length;
    final showArrows = n > 3;
    Widget arrow(String dir, IconData icon, double delta) => IconButton(
      key: Key('custom-scroll-$dir-${widget.keyPrefix}'),
      tooltip: dir == 'left' ? 'Scroll left' : 'Scroll right',
      icon: Icon(icon, size: 22, color: t.ink),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 44),
      onPressed: () => _step(delta),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        customHeading(context, widget.title, '$n option${n == 1 ? '' : 's'}'),
        Row(
          children: [
            if (showArrows) arrow('left', Icons.chevron_left, -220),
            Expanded(
              child: SingleChildScrollView(
                key: Key('custom-row-${widget.keyPrefix}'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    for (final id in widget.items)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: customPartTile(
                          context,
                          key: Key('custom-${widget.keyPrefix}-$id'),
                          preset: widget.preset,
                          id: id,
                          selected: id == widget.active,
                          onTap: () => widget.onPick(id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (showArrows) arrow('right', Icons.chevron_right, 220),
          ],
        ),
      ],
    );
  }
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

/// Press-and-hold trigger showing a borderless 4x proportional popup of a rosary component until released (R23.22).
class PartLoupeTrigger extends StatefulWidget {
  const PartLoupeTrigger({
    super.key,
    required this.preset,
    required this.id,
    this.fallbackSize = 44,
    required this.builder,
  });
  final String preset, id;
  final double fallbackSize;
  final Widget Function(BuildContext context, GlobalKey imageKey) builder;

  @override
  State<PartLoupeTrigger> createState() => _PartLoupeTriggerState();
}

class _PartLoupeTriggerState extends State<PartLoupeTrigger> {
  final _imgKey = GlobalKey();
  OverlayEntry? _entry;

  void _show() {
    _hide();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final box = _imgKey.currentContext?.findRenderObject() as RenderBox?;
    final base = box != null && box.hasSize && !box.size.isEmpty
        ? box.size
        : Size.square(widget.fallbackSize);
    final screen = MediaQuery.sizeOf(context);
    final rawW = base.width * 4, rawH = base.height * 4;
    final fit = math.min(
      1.0,
      math.min(screen.width * 0.88 / rawW, screen.height * 0.78 / rawH),
    );
    final w = rawW * fit, h = rawH * fit;
    _entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: ColoredBox(
          key: const Key('custom-part-loupe'),
          color: const Color(0x8C000000),
          child: Center(
            child: Image.asset(
              'assets/rosary/${widget.preset}/${widget.id}.webp',
              key: Key('custom-part-loupe-img-${widget.id}'),
              width: w,
              height: h,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
  }

  void _hide() {
    _entry?.remove();
    _entry = null;
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onLongPressStart: (_) => _show(),
    onLongPressEnd: (_) => _hide(),
    onLongPressCancel: _hide,
    child: widget.builder(context, _imgKey),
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
  return PartLoupeTrigger(
    preset: preset,
    id: id,
    builder: (_, imgKey) => SizedBox(
      width: 108,
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? rosarySelectionColor : Colors.transparent,
            width: 3,
          ),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: rosarySelectionColor.withValues(alpha: 0.65),
                blurRadius: 10,
              ),
          ],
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
                        key: imgKey,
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
