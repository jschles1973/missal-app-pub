// The rosary praying screen (specs/rosary requirements + design, approved): the step list drives Stage and Pray
// modes, the camera, the hand, the texts and read-aloud; the picture is drawn on the phone by the rosary engine.
// Throwaway preset picker in the top bar for this build (Jason 2026-12-16). R23.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/model.dart';
import '../../domain/rosary/hand_track.dart';
import '../../domain/rosary/lead_response.dart';
import '../../domain/rosary/plan.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../domain/rosary/sheet.dart';
import '../../state/rosary_sound.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/round_button.dart';
import '../../ui/widgets/screen_title.dart';
import 'measure.dart';
import 'mystery_chooser.dart';
import 'prayer_box.dart';
import 'rosary_picture.dart';
import 'rosary_reader.dart';
import 'rosary_views.dart';
import 'sound_panel.dart';
import 'title_box.dart';
import 'view_render.dart';

part 'rosary_texts.dart';

class RosaryScreen extends StatefulWidget {
  const RosaryScreen({
    super.key,
    required this.prayers,
    required this.settings,
    this.day,
  });
  final List<Prayer> prayers;
  final Settings settings;
  final DateTime? day;

  @override
  State<RosaryScreen> createState() => _RosaryScreenState();
}

class _RosaryScreenState extends State<RosaryScreen>
    with SingleTickerProviderStateMixin {
  final steps = rosarySteps();
  late var group = groupFor(widget.day ?? DateTime.now());
  bool choosing = true; // "Choose the Mysteries" comes first
  late final views = RosaryViews(
    '18',
    const RosaryLook(light: false, paperLum: 227),
  )..addListener(_changed);
  final sound = RosarySound();
  late final reader = RosaryReader(sound)..addListener(_changed);
  // the old view fades out while it glides to the new step's camera (Jason B07)
  late final fade =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 750),
        )
        ..addListener(_changed)
        ..addStatusListener(
          (s) => s == AnimationStatus.completed
              ? setState(() => old = null)
              : null,
        );
  ({int view, int node})? old;
  Map<String, dynamic>? marks; // where each group prayer's response begins
  RosaryMysteries? mysteries;
  RosaryLook? look;
  int at = 0, reveal = 4;
  double titleH = 0, cardH = 250; // cardH: the full mystery card, where a zoomed-out decade view starts
  // moving to a new view (Jason 21:25): 1 = cards out, old view zooms out to centre; 2 = crossfade, hand slides
  int phase = 0, _trans = 0;
  ({int view, int node})? from;
  static const controlsH = 76.0;

  RosaryStep get step => steps[at];

  @override
  void initState() {
    super.initState();
    RosaryMysteries.load().then(
      (m) => mounted ? setState(() => mysteries = m) : null,
    );
    rootBundle.loadString('assets/rosary/responses.json').then((j) {
      marks = jsonDecode(j) as Map<String, dynamic>;
      reader.respell = ((marks!['say'] as Map?) ?? const {})
          .cast<String, String>();
    });
    sound.load().catchError((Object _) {});
  }

  void _changed() => mounted ? setState(() {}) : null;

  /// Back to "Choose the Mysteries", the rosary at its start.
  void _restart() {
    reader.cancel();
    _trans++;
    setState(() {
      reader.on = false;
      at = 0;
      reveal = 4;
      phase = 0;
      old = null;
      choosing = true;
    });
    _prepare();
  }

  void _show(int r) =>
      setState(() => reveal = r); // title lines revealed while read

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final t = context.tokens;
    final next = RosaryLook(
      light: Theme.of(context).brightness == Brightness.light,
      paperLum: (t.paper.r + t.paper.g + t.paper.b) / 3 * 255,
    );
    if (look == null || look!.light != next.light) {
      look = next;
      views.reset(look: next).then((_) => _prepare());
    }
  }

  @override
  void dispose() {
    views.dispose();
    reader.dispose();
    fade.dispose();
    super.dispose();
  }

  /// Render the current view (and the opening, whose size sets the zoom) first, then the next step's view.
  void _prepare() {
    final v = step.view;
    final nxt = steps
        .skip(at + 1)
        .map((s) => s.view)
        .firstWhere((x) => x != v, orElse: () => v);
    // the view we are leaving stays while it zooms out and fades
    final hold = {nxt, ?from?.view, ?old?.view};
    views
        .ensure(0, keep: {v, ...hold})
        .then((_) => views.ensure(v, keep: hold))
        .then((_) => views.ensure(nxt, keep: {v, ...hold}));
  }

  void _go(int d, {bool auto = false}) {
    final n = (at + d).clamp(0, steps.length - 1);
    if (n == at) return;
    final was = step;
    if (reader.speaking) reader.cancel(); // cut off at once (B12)
    final change = was.view != steps[n].view && views[was.view] != null;
    _trans++;
    setState(() {
      at = n;
      reveal = 4;
      phase = 0;
      if (change && d > 0) {
        phase = 1;
        from = (view: was.view, node: was.node);
      } else if (change) {
        old = (view: was.view, node: was.node);
        fade.forward(from: 0);
      }
    });
    _prepare();
    if (phase == 1) {
      _transition(_trans);
      return;
    }
    // the holder crossfades to the pointer before reading (B04c)
    final swap = was.node < 0 && step.node >= 0;
    if (reader.on) {
      _read(wait: Duration(milliseconds: swap ? 700 : (auto ? 900 : 250)));
    }
  }

  /// New view (Jason 21:25): cards out, zoom out, beat; title back, views crossfade, hand slides; staged reading.
  Future<void> _transition(int t) async {
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (t != _trans || !mounted) return;
    final f = from!;
    setState(() {
      phase = 2;
      reveal = reader.on && step.title == TitleKind.mystery ? 2 : 4;
      old = (view: f.view, node: step.node);
      fade.forward(from: 0);
    });
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (t != _trans || !mounted) return;
    setState(() => phase = 0);
    if (reader.on) _read(wait: const Duration(milliseconds: 300));
  }

  /// Read aloud on or off; on reads the current step at once.
  void _toggleRead() {
    setState(() => reader.on = !reader.on);
    reader.on ? _read() : reader.cancel();
  }

  /// Stage fits the rosary; Pray: one zoom (B08), the hand track (B02), centred beside the crucifix (B03).
  RosaryCamera _camera(Size body, int view, int node) {
    final plan = views[view]!.plan;
    if (phase != 0 || (step.mode == RosaryMode.stage && view != 0)) {
      return _fit(body, plan);
    }
    if (step.mode == RosaryMode.stage || (view == 0 && node <= 0)) {
      // opening: in place until the Our Father (B04)
      final ys = [
        for (final b in plan.beads) b.at.y,
        for (final n in plan.nodes) n.at.y,
        plan.crucifixCentre.y + 60,
      ];
      final y0 = ys.reduce(math.min) - 40, y1 = ys.reduce(math.max) + 40;
      final room = body.height - controlsH;
      final k = math.min(body.width / 1150, room / (y1 - y0));
      final dy = math.min(
        body.height * step.anchor - k * (y0 + y1) / 2,
        room - k * y1,
      );
      return RosaryCamera(k, body.width / 2 - k * 560, dy);
    }
    final top = titleH + 12 + 50, bottom = body.height - controlsH - 50;
    final intro = views[0]?.plan ?? plan;
    final k = trackZoom([for (final n in intro.nodes) n.at.y], top, bottom);
    final ys = [for (final n in plan.nodes) n.at.y];
    final i = node.clamp(0, ys.length - 1);
    final tr = handTrack(ys, i, top, bottom, k);
    final x = plan.nodes[i].kind == 'crucifix' ? 0.7 : 0.8;
    return RosaryCamera(k, body.width * x - k * lineX, tr.dy);
  }

  /// Zoomed out and centred: the whole bead string (both Our Fathers, ten Aves) between the card and the controls.
  RosaryCamera _fit(Size body, ViewPlan plan) {
    // the old and the new view share one camera, so the crossfade doesn't jump (both views' beads included)
    final both = [plan, if (views[step.view] case final v?) v.plan];
    final ys = [
      for (final p in both)
        for (final n in p.nodes) n.at.y,
    ];
    final y0 = ys.reduce(math.min) - 60, y1 = ys.reduce(math.max) + 60;
    final top = cardH + 16, bottom = body.height - controlsH - 10;
    final k = math.min(body.width / 1150, (bottom - top) / (y1 - y0));
    return RosaryCamera(
      k,
      body.width / 2 - k * 560,
      (top + bottom) / 2 - k * (y0 + y1) / 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // cards are out while the rosary zooms out for a new view (a)
    final pray = step.mode == RosaryMode.pray && phase == 0,
        title = phase == 1 ? null : _title();
    return Scaffold(
      appBar: AppBar(
        title: const ScreenTitle('Rosary'),
        actions: [
          _picker(t),
          IconButton(
            key: const Key('rosary-sound'),
            tooltip: 'Sound',
            icon: const Icon(Icons.tune),
            onPressed: () => SoundPanel.show(context, sound),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (c, box) {
          final size = box.biggest;
          return Stack(
            children: [
              Positioned.fill(bottom: controlsH, child: _rosary(size)),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Measure(
                      onHeight: (h) => h != titleH
                          ? setState(() {
                              titleH = h;
                              if (step.title == TitleKind.mystery && !pray) {
                                cardH = math.max(cardH, h);
                              }
                            })
                          : null,
                      child: AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: reveal < 4 ? 0 : 300,
                        ), // the card appears at once while read (B04a)
                        child: title == null
                            ? const SizedBox(key: ValueKey('none'))
                            : TitleBox(
                                key: ValueKey('${title.name}$pray'),
                                info: title,
                                slim: pray && step.title != TitleKind.mystery,
                                reveal: reveal,
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: _prayer(pray)),
                    SizedBox(height: controlsH, child: _controls()),
                  ],
                ),
              ),
              // after the closing prayers (Jason 2026-12-16): pray again, or back to the Library
              if (at == steps.length - 1 && !choosing && phase == 0)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ActionButton(
                          key: const Key('begin-again'),
                          label: 'Begin Again?',
                          onTap: _restart,
                        ),
                        const SizedBox(height: 20),
                        ActionButton(
                          key: const Key('rosary-exit'),
                          label: 'Exit',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              if (choosing && mysteries != null)
                Positioned.fill(
                  child: MysteryChooser(
                    mysteries: mysteries!,
                    group: group,
                    onPick: (g) => setState(() => group = g),
                    onBegin: () => setState(() => choosing = false),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _prayer(bool pray) => Align(
    alignment: Alignment.topLeft,
    child: FractionallySizedBox(
      widthFactor: 0.6,
      child: AnimatedOpacity(
        opacity: pray ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        child: pray
            ? PrayerBox(
                label: step.label,
                lines: _lines(),
                settings: widget.settings,
                marks: marks?[step.prayer] as Map<String, dynamic>?,
                onNext: reader.autoAdvance ? null : () => _go(1),
              )
            : const SizedBox(),
      ),
    ),
  );

  /// The current view, and while it fades in, the previous one gliding to the new camera and fading out (B07).
  Widget _rosary(Size size) {
    final f = from,
        early = phase == 1 && f != null; // still the old view, zooming out
    final view = early ? f.view : step.view, node = early ? f.node : step.node;
    final l = views[view], parts = views.parts;
    if (l == null || parts == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final o = old, ol = o == null ? null : views[o.view];
    Widget pic(int view, int node, double opacity) => KeyedSubtree(
      key: ValueKey('${views.preset}-$view-${look?.light}'),
      child: Opacity(
        opacity: opacity,
        child: RosaryPicture(
          layers: views[view]!,
          parts: parts,
          camera: _camera(size, view, node),
          node: node,
          dark: !(look?.light ?? false),
          pulse: at,
        ),
      ),
    );
    final t = o == null ? 1.0 : Curves.easeInOut.transform(fade.value);
    return GestureDetector(
      onTapUp: (d) => _tapBead(d.localPosition, size),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 1 - 28 / r.height, 1],
        ).createShader(r),
        child: ClipRect(
          child: Stack(
            children: [
              if (!early && o != null && ol != null) pic(o.view, o.node, 1 - t),
              pic(view, node, early ? 1.0 : t),
            ],
          ),
        ),
      ),
    );
  }

  /// Tapping the current or the next bead moves on (Jason 2026-12-16).
  void _tapBead(Offset p, Size body) {
    final l = views[step.view];
    if (l == null) return;
    final cam = _camera(body, step.view, step.node);
    final c = (p - Offset(cam.dx, cam.dy)) / cam.scale;
    final nodes = l.plan.nodes,
        next = at + 1 < steps.length ? steps[at + 1] : null;
    final near = [
      if (step.node >= 0) nodes[step.node],
      if (next != null && next.view == step.view && next.node >= 0)
        nodes[next.node],
    ];
    if (near.any(
      (n) => (Offset(n.at.x, n.at.y) - c).distance * cam.scale < 40,
    )) {
      _go(1);
    }
  }

  Widget _controls() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      RoundButton(
        tip: 'Back',
        icon: Icons.skip_previous,
        onTap: at > 0 ? () => _go(-1) : null,
        gap: 0,
      ),
      RoundButton(
        key: const Key('read-aloud'),
        tip: reader.on ? 'Pause reading' : 'Read aloud',
        icon: reader.on ? Icons.pause : Icons.play_arrow,
        onTap: _toggleRead,
        gap: 28,
      ),
      RoundButton(
        tip: 'Next',
        icon: Icons.skip_next,
        onTap: at < steps.length - 1 ? () => _go(1) : null,
        gap: 28,
      ),
    ],
  );

  /// The bar shows the preset's number only; the menu opens wide enough for the full names (B15).
  Widget _picker(MissalTokens t) => DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      key: const Key('rosary-preset'),
      value: views.preset,
      menuWidth: 260,
      alignment: AlignmentDirectional.centerEnd,
      style: TextStyle(fontSize: 14, color: t.ink),
      selectedItemBuilder: (_) => [
        for (final id in rosaryPresets.keys) Center(child: Text(id)),
      ],
      items: [
        for (final e in rosaryPresets.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text('${e.key}  ${e.value}', softWrap: false),
          ),
      ],
      onChanged: (id) {
        if (id == null || id == views.preset) return;
        setState(() {
          old = null;
          phase = 0;
          _trans++;
        });
        views.reset(preset: id).then((_) => _prepare());
      },
    ),
  );
}
