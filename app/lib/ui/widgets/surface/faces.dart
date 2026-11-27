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
  });
  final String label;
  final bool selected, italic;
  final VoidCallback onTap;

  /// Fixed whatever the text size; the rail's chips are a little shorter.
  final double height;

  /// A pill for choices; the parts rail uses beveled rectangles like the top buttons (Jason).
  final double radius;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final text = Text(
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
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: selected
          ? DecoratedBox(
              key: const Key('option-on'),
              decoration: BoxDecoration(
                borderRadius: r,
                border: Border.all(color: m.edge, width: 1.4),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [m.activeHi, m.activeLo],
                ),
              ),
              child: tap,
            )
          : ControlFace(radius: radius, child: tap),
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
