// A speaker's bead in the Mass text, drawn by the diagram's own code (R3.6, R5.11).

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/tokens.dart';
import 'drawing.dart';

/// The diagram's bead for [who], [height] tall, so text and diagram always match.
class SpeakerBead extends StatelessWidget {
  const SpeakerBead(this.who, {super.key, required this.height});

  final String who;
  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    speakerBeadSvg(who, context.tokens),
    width: height * speakerBeadWidth / speakerBeadHeight,
    height: height,
  );
}
