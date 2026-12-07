// The diagram box in the Mass screen's title card and the Diagram key (R5.8, R2.8).

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/model.dart';
import '../../theme/tokens.dart';
import 'drawing.dart';
import 'speaker_bead.dart';
import 'positions.dart';
import 'posture.dart';

/// The box's size, for scaling it on the Mass screen.
const double sanctuaryBoxWidth = 200, sanctuaryBoxHeight = 94;

/// The diagram box: your posture in the people's color, a thin line, then the sanctuary (style guide §8.4).
class SanctuaryBox extends StatelessWidget {
  const SanctuaryBox({
    super.key,
    required this.form,
    required this.pos,
    required this.up,
    required this.gospelSide,
    this.solemn = false,
  });

  final String form;

  /// Solemn High Mass: the deacon and subdeacon are drawn too.
  final bool solemn;
  final String pos;
  final Posture up;
  final bool gospelSide;

  /// The map's height on screen; its width follows from the shared frame.
  static const double _mapH = 78;

  /// Half the space under the posture word's baseline, measured with Source Sans 3 at 11.
  static const double _descentShift = 2.25;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cap = sanctuaryCaption(form, pos, solemn: solemn);
    return Semantics(
      label: '${postureName(up)}. $cap',
      child: Container(
        width: sanctuaryBoxWidth,
        height: sanctuaryBoxHeight,
        padding: const EdgeInsets.fromLTRB(4, 6, 2, 6),
        decoration: BoxDecoration(
          color: t.diagramBg,
          border: Border.all(color: t.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              // Down by half the word's empty descent, so the inked group sits centered (Jason, 2026-12-05).
              child: Transform.translate(
                offset: const Offset(0, _descentShift),
                child: Column(
                  key: const Key('diagram-posture-group'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // The people's ℟ bead, as in the text, names who takes this posture (Jason, 2026-12-07).
                    const SpeakerBead('℟', key: Key('diagram-all'), height: 20),
                    const SizedBox(height: 3),
                    SvgPicture.string(
                      postureSvg(up, speakerColor('℟', t)),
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
      ),
    );
  }
}
