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
  double titleH = 0;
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
    views
        .ensure(0, keep: {v, nxt})
        .then((_) => views.ensure(v, keep: {nxt}))
        .then((_) => views.ensure(nxt, keep: {v}));
  }

  void _go(int d, {bool auto = false}) {
    final n = (at + d).clamp(0, steps.length - 1);
    if (n == at) return;
    final was = step;
    if (reader.speaking) reader.cancel(); // cut off at once (B12)
    setState(() {
      at = n;
      reveal = 4;
      if (was.view != step.view && views[was.view] != null) {
        old = (view: was.view, node: was.node);
        fade.forward(from: 0);
      }
    });
    _prepare();
    final swap =
        was.node < 0 &&
        step.node >=
            0; // holder crossfades to the pointer before reading (B04c)
    if (reader.on) {
      _read(wait: Duration(milliseconds: swap ? 700 : (auto ? 900 : 250)));
    }
  }

  /// Read aloud on or off; on reads the current step at once.
  void _toggleRead() {
    setState(() => reader.on = !reader.on);
    reader.on ? _read() : reader.cancel();
  }

  /// This step's English for the voice (℣ parts only when you respond); announcements reveal the title (B11).
  void _read({Duration wait = Duration.zero}) {
    final m = mysteries;
    final List<SpokenPart> parts;
    void show(int r) => setState(() => reveal = r);
    if (step.prayer != null) {
      final mk = marks?[step.prayer] as Map<String, dynamic>?;
      final lines = [
        for (final l in _lines()) lineSplit(l.who, l.la, l.en, mk),
      ];
      final leadOnly =
          sound.mode == ReadMode.lead &&
          mk?['whole'] != true; // Fatima Prayer: always whole (B06)
      parts = [(spokenText(lines, leadOnly: leadOnly), null)];
    } else if (step.title == TitleKind.mystery && m != null) {
      // the group stays; the name and picture, the verse, then the fruit appear as each is read (B11)
      final x = m.mystery(group, step.mystery);
      show(1);
      parts = [
        (
          'The ${ordinal(step.mystery)} ${m.title(group).split(' ')[1]} Mystery. ${x.name}.',
          () => show(2),
        ),
        (x.verse, () => show(3)),
        ('The fruit of the mystery: ${x.fruit}.', () => show(4)),
      ];
    } else if (step.title == TitleKind.opening &&
        step.prayer == null &&
        m != null) {
      // the card appears at once, empty; the group fades in as read, then "Opening prayers" with its verse (B04a)
      show(0);
      parts = [
        ('${m.title(group)}.', () => show(1)),
        (m.openingVerse, () => show(4)),
      ];
    } else {
      parts = const [];
    }
    if (at == steps.length - 1) reader.on = false;
    reader.read(parts, () => _go(1, auto: true), wait: wait);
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
        verse: m.openingVerse,
      ),
      TitleKind.closing => TitleInfo(group: g, name: 'Closing prayers'),
      _ => () {
        final x = m.mystery(group, step.mystery);
        return TitleInfo(
          group: g,
          name: '${ordinal(step.mystery)} Mystery: ${x.name}',
          ref: x.ref,
          fruit: x.fruit,
          verse: x.verse,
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

  /// Stage fits the rosary; Pray: one zoom (B08), the hand track (B02), centred beside the crucifix (B03).
  RosaryCamera _camera(Size body, int view, int node) {
    final plan = views[view]!.plan;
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
              Positioned.fill(bottom: controlsH, child: _rosary(size)),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Measure(
                      onHeight: (h) =>
                          h != titleH ? setState(() => titleH = h) : null,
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
    final l = views[step.view], parts = views.parts;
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
              if (o != null && ol != null) pic(o.view, o.node, 1 - t),
              pic(step.view, step.node, t),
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
        setState(() => old = null);
        views.reset(preset: id).then((_) => _prepare());
      },
    ),
  );
}
