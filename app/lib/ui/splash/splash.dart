// The start-up splash (card A): chalice under turning beams, MISSAL, tagline, maker's line,
// version (R16).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../platform/app_version.dart';
import '../theme/tokens.dart';
import 'beams.dart';
import 'maker_line.dart';

/// How long the splash shows before it fades into the app.
const splashHold = Duration(milliseconds: 2800);
const _fadeOut = Duration(milliseconds: 500);

/// What a screen reader says for the whole splash (R16.7).
const splashLabel =
    'Missal. Two Forms. One Mass. One App. From Quinidore Labs.';

/// Shows [Splash] over [child] once, then removes it.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> {
  bool _leaving = false, _gone = false;

  void _leave() {
    if (_leaving) return;
    setState(() => _leaving = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_gone)
          AnimatedOpacity(
            opacity: _leaving ? 0 : 1,
            duration: _fadeOut,
            onEnd: () => setState(() => _gone = true),
            child: IgnorePointer(
              ignoring: _leaving,
              child: Splash(onDone: _leave),
            ),
          ),
      ],
    );
  }
}

/// The splash itself; taps skip it. [at] freezes the clock (for previews).
class Splash extends StatefulWidget {
  const Splash({super.key, this.onDone, this.at, this.version});

  final VoidCallback? onDone;
  final Duration? at;

  /// Shown at the bottom; null asks the platform.
  final String? version;

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(minutes: 1),
  );
  String? _version;

  @override
  void initState() {
    super.initState();
    _version = widget.version;
    if (_version == null) {
      appBuildLine().then((v) => mounted ? setState(() => _version = v) : null);
    }
    if (widget.at == null) {
      _clock.forward();
      Future.delayed(splashHold, () => mounted ? widget.onDone?.call() : null);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        key: const Key('splash'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onDone,
        // No Material above the Navigator: this stops the yellow underline.
        child: Material(
          type: MaterialType.transparency,
          child: Semantics(
            label: splashLabel,
            excludeSemantics: true,
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final s =
                    (widget.at ?? _clock.lastElapsedDuration ?? Duration.zero)
                        .inMicroseconds /
                    1e6;
                return _frame(context, s, still);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(BuildContext context, double s, bool still) {
    double ramp(double a, double b) => ((s - a) / (b - a)).clamp(0.0, 1.0);
    final ease = Curves.easeInOut.transform;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final u = (w < h * .5625 ? w : h * .5625) / 540;
        final host = Offset(w / 2, h * .29);
        final k = 300 * u / 512;
        final bottom = MediaQuery.of(context).viewPadding.bottom;
        return DecoratedBox(
          decoration: _background,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: BeamsPainter(
                    center: host,
                    unit: u,
                    angle: still ? 0 : s * 6 * 3.14159265 / 180,
                    beams: still ? 1 : .9 * ease(ramp(.1, 1.1)),
                  ),
                ),
              ),
              Positioned(
                left: host.dx - 96 * k,
                top: host.dy - 72 * k,
                width: 192 * k,
                height: 368 * k,
                child: Image.asset('assets/splash/chalice.png'),
              ),
              ..._words(h, u),
              Positioned(
                left: 0,
                right: 0,
                bottom: bottom + 64,
                child: Opacity(
                  opacity: still ? 1 : ease(ramp(.8, 1.6)),
                  child: MakerLine(unit: u),
                ),
              ),
              if (_version case final v?) _versionLine(v, bottom),
            ],
          ),
        );
      },
    );
  }

  static const _background = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(0, -.32),
      radius: 1.25,
      colors: [
        SplashColors.navyLight,
        SplashColors.navy,
        SplashColors.navyDeep,
      ],
      stops: [0, .45, 1],
    ),
  );

  // MISSAL and the tagline under it (R16.1).
  List<Widget> _words(double h, double u) => [
    Positioned(
      left: 0,
      right: 0,
      top: h * .583,
      // Letter spacing trails the last letter; pad the left to match.
      child: Padding(
        padding: EdgeInsets.only(left: 80 * u * .22),
        child: Text(
          'MISSAL',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'EB Garamond',
            fontSize: 80 * u,
            fontWeight: FontWeight.w500,
            letterSpacing: 80 * u * .22,
            color: SplashColors.word,
            shadows: const [
              Shadow(color: Color(0x59FFF0C8), blurRadius: 8),
              Shadow(color: Color(0x4DFFFAE6), blurRadius: 4),
            ],
          ),
        ),
      ),
    ),
    Positioned(
      left: 0,
      right: 0,
      top: h * .583 + 100 * u,
      child: Text(
        'Two Forms. One Mass. One App.',
        key: const Key('splash-tagline'),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'EB Garamond',
          fontStyle: FontStyle.italic,
          fontSize: 26 * u,
          color: SplashColors.word.withValues(alpha: .85),
        ),
      ),
    ),
  ];

  Widget _versionLine(String v, double bottom) => Positioned(
    left: 0,
    right: 0,
    bottom: bottom + 28,
    child: Text(
      v,
      key: const Key('splash-version'),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Source Sans 3',
        fontSize: 12,
        letterSpacing: .6,
        color: SplashColors.word.withValues(alpha: .6),
      ),
    ),
  );
}
