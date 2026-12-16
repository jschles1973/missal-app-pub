// The rosary praying screen (specs/rosary requirements + design, approved): the step list drives Stage and Pray
// modes, the camera, the hand and the texts; the picture is drawn on the phone by the rosary engine. Throwaway
// preset picker in the top bar for this build (Jason 2026-12-16). R23.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/model.dart';
import '../../domain/rosary/decade_path.dart' show botPbY;
import '../../domain/rosary/hand_track.dart';
import '../../domain/rosary/lead_response.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../domain/rosary/sheet.dart';
import '../../state/rosary_sound.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/round_button.dart';
import '../../ui/widgets/screen_title.dart';
import 'prayer_box.dart';
import 'rosary_picture.dart';
import 'rosary_reader.dart';
import 'rosary_views.dart';
import 'sound_panel.dart';
import 'title_box.dart';
import 'view_render.dart';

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

class _RosaryScreenState extends State<RosaryScreen> {
  final steps = rosarySteps();
  late final group = groupFor(widget.day ?? DateTime.now());
  late final views = RosaryViews(
    '18',
    const RosaryLook(light: false, paperLum: 227),
  )..addListener(_changed);
  final sound = RosarySound();
  late final reader = RosaryReader(sound)..addListener(_changed);
  Map<String, dynamic>? marks; // where each group prayer's response begins
  RosaryMysteries? mysteries;
  RosaryLook? look;
  int at = 0;
  double titleH = 0;
  static const controlsH = 76.0;

  RosaryStep get step => steps[at];

  @override
  void initState() {
    super.initState();
    RosaryMysteries.load().then(
      (m) => mounted ? setState(() => mysteries = m) : null,
    );
    rootBundle
        .loadString('assets/rosary/responses.json')
        .then((j) => marks = jsonDecode(j) as Map<String, dynamic>);
    sound.load().catchError((Object _) {});
  }

  void _changed() => mounted ? setState(() {}) : null;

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
    super.dispose();
  }

  /// Render the current view first, then the next step's view in the background.
  void _prepare() {
    final v = step.view;
    final nxt = steps
        .skip(at + 1)
        .map((s) => s.view)
        .firstWhere((x) => x != v, orElse: () => v);
    views.ensure(v, keep: {nxt}).then((_) => views.ensure(nxt, keep: {v}));
  }

  void _go(int d) {
    final n = (at + d).clamp(0, steps.length - 1);
    if (n == at) return;
    if (reader.speaking) reader.cancel();
    setState(() => at = n);
    _prepare();
    if (reader.on) _read();
  }

  /// Read aloud on or off; on reads the current step at once.
  void _toggleRead() {
    setState(() => reader.on = !reader.on);
    reader.on ? _read() : reader.cancel();
  }

  /// This step's English for the voice: the prayer (split ℣/℟), or the announcement.
  void _read() {
    final m = mysteries;
    final List<LeadResponse> lines;
    if (step.prayer != null) {
      final mk = marks?[step.prayer] as Map<String, dynamic>?;
      lines = [for (final l in _lines()) leadResponse(l.la, l.en, mk)];
    } else {
      final text = switch (step.title) {
        TitleKind.opening when step.node < 0 && at > 0 => 'Opening prayers.',
        TitleKind.mystery when m != null =>
          'The ${ordinal(step.mystery)} ${m.title(group).split(' ')[1]} Mystery. '
              '${m.mystery(group, step.mystery).name}. The fruit of the mystery: ${m.mystery(group, step.mystery).fruit}.',
        _ => '',
      };
      lines = [LeadResponse('', text, '', '')];
    }
    if (at == steps.length - 1) reader.on = false;
    reader.read(lines, () => _go(1));
  }

  /// Tapping the current or the next bead moves on (Jason 2026-12-16).
  void _tapBead(Offset p, Size body) {
    final l = views[step.view];
    if (l == null) return;
    final cam = _camera(body, step.view);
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

  TitleInfo? _title() {
    final m = mysteries;
    if (m == null || step.title == TitleKind.none) return null;
    final g = m.title(group);
    return switch (step.title) {
      TitleKind.opening => TitleInfo(
        group: g,
        name: 'Opening prayers',
        ref: m.openingRef,
      ),
      TitleKind.closing => TitleInfo(group: g, name: 'Closing prayers'),
      _ => () {
        final x = m.mystery(group, step.mystery);
        return TitleInfo(
          group: g,
          name: '${ordinal(step.mystery)} Mystery: ${x.name}',
          ref: x.ref,
          fruit: x.fruit,
          picture: x.picture,
        );
      }(),
    };
  }

  List<Line> _lines() {
    final p = widget.prayers.where((p) => p.id == step.prayer).firstOrNull;
    if (p == null) return const [];
    final ls = step.lines;
    return ls == null
        ? p.lines
        : [
            for (final i in ls)
              if (i < p.lines.length) p.lines[i],
          ];
  }

  RosaryCamera _camera(Size body, int view) {
    final plan = views[view]!.plan, sh = views.parts!.sheet;
    if (step.mode == RosaryMode.stage) {
      // fit to the width (Jason); a tall decade view also fits the height above the controls, never under them
      final ys = [
        for (final b in plan.beads) b.at.y,
        for (final n in plan.nodes) n.at.y,
        plan.crucifixCentre.y + 60,
      ];
      final y0 = ys.reduce((a, b) => a < b ? a : b) - 40,
          y1 = ys.reduce((a, b) => a > b ? a : b) + 40;
      final room = body.height - controlsH;
      final k = [
        body.width / 1150,
        room / (y1 - y0),
      ].reduce((a, b) => a < b ? a : b);
      final dy = math.min(
        body.height * step.anchor - k * (y0 + y1) / 2,
        room - k * y1,
      );
      return RosaryCamera(k, body.width / 2 - k * 560, dy);
    }
    final top = titleH + 12 + 50, bottom = body.height - controlsH - 50;
    final ys = [for (final n in plan.nodes) n.at.y];
    final tr = handTrack(
      ys,
      step.node.clamp(0, ys.length - 1),
      top,
      bottom,
      span: view == 0 ? null : (botPbY - 99) * sh.scale,
    );
    return RosaryCamera(tr.scale, body.width * 0.8 - tr.scale * lineX, tr.dy);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pray = step.mode == RosaryMode.pray, title = _title();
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
              Positioned.fill(bottom: controlsH, child: _rosary(size, t)),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Measure(
                      onHeight: (h) =>
                          h != titleH ? setState(() => titleH = h) : null,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: title == null
                            ? const SizedBox(key: ValueKey('none'))
                            : TitleBox(
                                key: ValueKey('${title.name}$pray'),
                                info: title,
                                slim: pray && step.title != TitleKind.mystery,
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Align(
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
                                    marks:
                                        marks?[step.prayer]
                                            as Map<String, dynamic>?,
                                    onNext: reader.autoAdvance
                                        ? null
                                        : () => _go(1),
                                  )
                                : const SizedBox(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: controlsH, child: _controls()),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _rosary(Size size, MissalTokens t) {
    final v = step.view, l = views[v], parts = views.parts;
    if (l == null || parts == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final body = Size(size.width, size.height);
    return GestureDetector(
      onTapUp: (d) => _tapBead(d.localPosition, body),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 1 - 28 / r.height, 1],
        ).createShader(r),
        child: ClipRect(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: RosaryPicture(
              key: ValueKey('${views.preset}-$v-${look?.light}'),
              layers: l,
              parts: parts,
              camera: _camera(body, v),
              node: step.node,
              dark: !(look?.light ?? false),
            ),
          ),
        ),
      ),
    );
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

  Widget _picker(MissalTokens t) => DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      key: const Key('rosary-preset'),
      value: views.preset,
      style: TextStyle(fontSize: 14, color: t.ink),
      // the bar shows the preset's number only; the menu names them
      selectedItemBuilder: (_) => [
        for (final id in rosaryPresets.keys) Center(child: Text(id)),
      ],
      items: [
        for (final e in rosaryPresets.entries)
          DropdownMenuItem(value: e.key, child: Text('${e.key} ${e.value}')),
      ],
      onChanged: (id) {
        if (id == null || id == views.preset) return;
        views.reset(preset: id).then((_) => _prepare());
      },
    ),
  );
}

/// Reports its child's height after layout (the title box decides where Pray mode's hand track starts).
class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onHeight, super.child});
  final void Function(double) onHeight;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasure(onHeight);
  @override
  void updateRenderObject(BuildContext context, _RenderMeasure r) =>
      r.onHeight = onHeight;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);
  void Function(double) onHeight;
  double? _last;
  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h != _last) {
      _last = h;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(h));
    }
  }
}
