// Small faces in the theme's material: buttons, choice options, card ink and panels
// (R22, Jason 2026-11-27).
part of 'raised.dart';

/// A small button's face in the theme's control material: gradient, texture, rims, gold edge.
class ControlFace extends StatelessWidget {
  const ControlFace({
    super.key,
    required this.child,
    this.radius = 10,
    this.colors,
  });
  final Widget child;
  final double radius;

  /// The face's own gradient (the diagram's), in place of the control colors.
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: m.edge, width: 1.4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? [m.controlHi, m.controlLo],
        ),
        boxShadow: [
          BoxShadow(color: m.shadow, blurRadius: 5, offset: const Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: _Texture(m.texture, r)),
            Positioned.fill(child: _Rims(m, r)),
            child,
          ],
        ),
      ),
    );
  }
}

/// One option of a choice row: the control face, or the active color when picked (Jason).
class OptionChip extends StatelessWidget {
  const OptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.italic = false,
    this.height = 36,
    this.radius = 999,
    this.color,
    this.icon,
    this.ring = false,
  });
  final String label;
  final bool selected, italic;

  /// A hymn's or a season's own color for this pill (R3.29); null = the style's.
  final Color? color;

  /// An icon before the words, e.g. 'sung' on a Hymn pill.
  final String? icon;

  /// A second ring in the style's edge color: the Latin (or Greek) pill (R3.29).
  final bool ring;
  final VoidCallback onTap;

  /// Fixed whatever the text size; the rail's chips are a little shorter.
  final double height;

  /// A pill for choices; the parts rail uses beveled rectangles like the top buttons (Jason).
  final double radius;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final words = Text(
      label,
      maxLines: 1,
      style: TextStyle(
        fontFamily: context.tokens.uiFont,
        fontSize: 13,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
        color: selected ? m.activeInk : m.controlInk,
      ),
    );
    final text = icon == null
        ? words
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              MissalIcon(
                icon!,
                size: 15,
                color: selected ? m.activeInk : color ?? m.controlInk,
              ),
              const SizedBox(width: 5),
              words,
            ],
          );
    final r = BorderRadius.circular(radius);
    final tap = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        mouseCursor: MouseCursor.defer,
        // A fixed height; a larger text size only widens the option (Jason).
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: text,
        ),
      ),
    );
    final c = color;
    final face = selected
        ? DecoratedBox(
            key: const Key('option-on'),
            decoration: BoxDecoration(
              borderRadius: r,
              border: Border.all(
                color: c ?? m.edge,
                width: c == null ? 1.4 : 2,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c == null
                    ? [m.activeHi, m.activeLo]
                    : [
                        Color.lerp(c, Colors.white, 0.08)!,
                        Color.lerp(c, Colors.black, 0.3)!,
                      ],
              ),
            ),
            child: tap,
          )
        : c == null
        ? ControlFace(radius: radius, child: tap)
        : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              border: Border.all(color: c, width: 2),
            ),
            child: ControlFace(radius: radius, child: tap),
          );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: ring
          ? Container(
              key: const Key('option-ring'),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius + 3),
                border: Border.all(color: m.edge, width: 1.2),
              ),
              child: face,
            )
          : face,
    );
  }
}

/// [child]'s text, icons and text buttons in the card's ink, for content on a [RaisedSurface].
class CardInk extends StatelessWidget {
  const CardInk({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          onSurface: m.cardInk,
          onSurfaceVariant: m.cardInk,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: m.cardInk),
        ),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: m.cardInk),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: m.cardInk),
          child: child,
        ),
      ),
    );
  }
}

/// A panel of rows (Settings groups, lists): page chrome, texture, gold edge; page ink (Jason).
class ThemedPanel extends StatelessWidget {
  const ThemedPanel({super.key, required this.child, this.radius = 14});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.chrome;
    return ControlFace(
      radius: radius,
      colors: [c, Color.lerp(c, Colors.black, 0.06)!],
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}
