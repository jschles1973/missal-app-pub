// Live preview header for the Rosary Customization screen (R23.20, Jason 2026-12-21): draws the intro strand and a
// compact 5-decade strip from the rosary's actual exported part images and BeadPattern math.
import 'package:flutter/material.dart';

import '../../domain/rosary/bead_pattern.dart';
import '../../domain/rosary/rosary_custom.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import 'view_render.dart';

class RosaryCustomPreview extends StatelessWidget {
  const RosaryCustomPreview({
    super.key,
    required this.preset,
    required this.effectiveSheet,
    required this.custom,
    required this.options,
    this.onFullScreen,
  });
  final String preset;
  final Map<String, dynamic> effectiveSheet;
  final RosaryCustom custom;
  final RosaryOptions options;
  final VoidCallback? onFullScreen;

  String _asset(String part) => 'assets/rosary/$preset/$part.webp';

  Widget _bead(String part, double size, Variation? v) {
    final img = Image.asset(
      _asset(part),
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
    );
    if (v == null) return img;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(varyMatrix(v.bright, v.warm, v.sat)),
      child: img,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    final cfg = effectiveSheet['cfg'] as Map<String, dynamic>;
    final parts = cfg['parts'] as Map<String, dynamic>;
    final pat = BeadPattern(cfg);
    final cx = parts['CX'] as String;
    final cp = parts['CP'] as String;
    final tileName =
        (effectiveSheet['chain_tile_name'] as String?) ?? 'chain_tile';
    final aveMode = custom.aveMode ?? options.defaultAveMode;
    final variation = custom.variation ?? options.defaultVariation;
    final modeText = switch (aveMode) {
      'multi' => 'Multi-color',
      'by_decade' => 'By Decade',
      _ => 'Single',
    };
    final varText = switch (variation) {
      'strong' => 'Full var',
      'subtle' => 'Mild var',
      _ => 'No var',
    };
    return RaisedSurface(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'LIVE PREVIEW',
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 12,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w600,
                  color: m.edge,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$modeText · $varText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: onFullScreen == null
                      ? TextAlign.right
                      : TextAlign.center,
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 12.5,
                    color: m.cardMuted,
                  ),
                ),
              ),
              if (onFullScreen != null) ...[
                const SizedBox(width: 8),
                Material(
                  color: m.cardHi.withValues(alpha: 0.9),
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: m.edge),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Tooltip(
                    message: 'Full screen',
                    child: InkWell(
                      key: const Key('custom-preview-full-screen'),
                      borderRadius: BorderRadius.circular(6),
                      onTap: onFullScreen,
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.fullscreen,
                          size: 17,
                          color: m.cardInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 68,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Horizontal chain/cord strip behind the intro beads
                Positioned(
                  left: 42,
                  right: 36,
                  child: ClipRect(
                    child: SizedBox(
                      height: 12,
                      child: RotatedBox(
                        quarterTurns: 1,
                        child: Image.asset(
                          _asset(tileName),
                          repeat: ImageRepeat.repeatY,
                          fit: BoxFit.fitWidth,
                          gaplessPlayback: true,
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RotatedBox(
                      quarterTurns: 3,
                      child: Image.asset(
                        _asset(cx),
                        height: 60,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
                    _bead(pat.paterPart(0), 22, null),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 1; i <= 3; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _bead(
                              pat.avePart(introAve(i)),
                              18,
                              pat.variation(introAve(i)),
                            ),
                          ),
                      ],
                    ),
                    _bead(pat.paterPart(1), 22, null),
                    RotatedBox(
                      quarterTurns: 3,
                      child: Image.asset(
                        _asset(cp),
                        height: 44,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 12, color: m.edge.withValues(alpha: 0.3)),
          // All 5 decades with Pater + all 10 Ave beads (1..10) so per-bead decade patterns are clear (Jason 2026-12-21)
          for (var d = 1; d <= 5; d++)
            Padding(
              key: Key('preview-decade-$d'),
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      'D$d',
                      style: TextStyle(
                        fontFamily: t.textFont,
                        fontSize: 11,
                        color: m.cardMuted,
                      ),
                    ),
                  ),
                  _bead(pat.paterPart(d), 16, null),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var b = 1; b <= 10; b++)
                          _bead(
                            pat.avePart(ave(d, b)),
                            14,
                            pat.variation(ave(d, b)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
