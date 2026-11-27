// The diagram box on the Mass screen and the small diagram in the text (R5.6, R5.8, R5.9).

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/model.dart';
import '../../theme/tokens.dart';
import '../surface/raised.dart';
import 'drawing.dart';
import 'positions.dart';
import 'posture.dart';

/// The box's size, for placing and dragging it on the Mass screen.
const double sanctuaryBoxWidth = 200, sanctuaryBoxHeight = 94;

/// The floating diagram box: your posture in the people's color, a thin line, then the sanctuary (style guide §8.4).
class SanctuaryBox extends StatelessWidget {
  const SanctuaryBox({
    super.key,
    required this.form,
    required this.pos,
    required this.up,
    required this.gospelSide,
    required this.seeThrough,
    required this.onMinimize,
    this.solemn = false,
    this.flat = false,
  });

  final String form;

  /// In the Mass screen's header (Jason): no shadow and no minimize button.
  final bool flat;

  /// Solemn High Mass: the deacon and subdeacon are drawn too.
  final bool solemn;
  final String pos;
  final Posture up;
  final bool gospelSide;
  final bool seeThrough;
  final VoidCallback onMinimize;

  /// The map's height on screen; its width follows from the shared frame.
  static const double _mapH = 78;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cap = sanctuaryCaption(form, pos, solemn: solemn);
    return Semantics(
      label: '${postureName(up)}. $cap',
      child: _face(
        t,
        Container(
          width: sanctuaryBoxWidth,
          height: sanctuaryBoxHeight,
          padding: const EdgeInsets.fromLTRB(4, 6, 2, 6),
          decoration: solid
              ? null
              : BoxDecoration(
                  color: seeThrough
                      ? t.diagramBg.withValues(alpha: 0.55)
                      : t.diagramBg,
                  border: Border.all(color: t.line),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: flat
                      ? null
                      : const [
                          BoxShadow(blurRadius: 10, color: Color(0x33000000)),
                        ],
                ),
          child: Stack(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.string(
                          postureSvg(up, t.people),
                          key: const Key('diagram-posture'),
                          width: 30,
                          height: 30,
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            postureName(up),
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: t.uiFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: t.people,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    key: const Key('diagram-rule'),
                    width: 1,
                    margin: const EdgeInsets.fromLTRB(3, 2, 5, 2),
                    color: t.line,
                  ),
                  SvgPicture.string(
                    sanctuarySvg(
                      t,
                      form,
                      pos,
                      gospelSide: gospelSide,
                      solemn: solemn,
                    ),
                    key: const Key('diagram-map'),
                    width: _mapH * mapWidth / mapHeight,
                    height: _mapH,
                  ),
                ],
              ),
              if (!flat)
                Positioned(
                  top: -4,
                  right: 0,
                  child: InkWell(
                    key: const Key('diagram-min'),
                    onTap: onMinimize,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(Icons.remove, size: 16, color: t.muted),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The floating box when solid: the theme's texture, shading and gold edge (Jason).
  bool get solid => !seeThrough && !flat;

  Widget _face(MissalTokens t, Widget child) => !solid
      ? child
      : ControlFace(
          key: const Key('diagram-face'),
          radius: 12,
          colors: [t.diagramBg, Color.lerp(t.diagramBg, Colors.black, 0.08)!],
          child: child,
        );
}

/// A small diagram in the text (R5.6), sized from the prayer text size [size] (R5.8).
class SanctuaryInline extends StatelessWidget {
  const SanctuaryInline({
    super.key,
    required this.form,
    required this.pos,
    required this.up,
    required this.gospelSide,
    required this.size,
    this.solemn = false,
  });

  final String form;
  final String pos;
  final Posture up;
  final bool gospelSide;
  final bool solemn;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cap = sanctuaryCaption(form, pos, solemn: solemn);
    final mapH = size * 3.25;
    return Semantics(
      container: true,
      label: '${postureName(up)}. $cap',
      child: ExcludeSemantics(
        // Its own tint, so it stands apart from the text (Jason).
        child: Container(
          padding: EdgeInsets.all(size * 0.4),
          decoration: BoxDecoration(
            color: t.diagramBg,
            borderRadius: BorderRadius.circular(size * 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    children: [
                      SvgPicture.string(
                        postureSvg(up, t.people),
                        width: size * 1.5,
                        height: size * 1.5,
                      ),
                      Text(
                        postureName(up),
                        style: TextStyle(
                          fontFamily: t.uiFont,
                          fontSize: size * 0.55,
                          fontWeight: FontWeight.w700,
                          color: t.people,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: size * 0.5),
                  SvgPicture.string(
                    sanctuarySvg(
                      t,
                      form,
                      pos,
                      gospelSide: gospelSide,
                      solemn: solemn,
                    ),
                    width: mapH * mapWidth / mapHeight,
                    height: mapH,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                cap,
                style: TextStyle(
                  fontFamily: t.uiFont,
                  fontStyle: FontStyle.italic,
                  fontSize: size * 0.62,
                  color: t.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
