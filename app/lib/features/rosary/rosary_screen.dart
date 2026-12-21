// The rosary praying screen (specs/rosary requirements + design, approved): the step list drives Stage and Pray
// modes, the camera, the hand, the texts and read-aloud; the picture is drawn on the phone by the rosary engine.
// Throwaway preset picker in the top bar for this build (Jason 2026-12-16). R23.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/widgets/home_button.dart';
import '../../data/rosary_mysteries.dart';
import '../../domain/model.dart';
import '../../domain/rosary/hand_track.dart';
import '../../domain/rosary/lead_response.dart';
import '../../domain/rosary/plan.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../domain/rosary/sheet.dart';
import '../../domain/rosary/view_fit.dart';
import '../../platform/media_session.dart';
import '../../platform/screen_state.dart';
import '../../state/rosary_progress.dart';
import '../../state/rosary_sound.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/round_button.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/settings_button.dart';
import 'prayer_choices_screen.dart';
import 'measure.dart';
import 'mystery_wash.dart';
import 'action_button.dart';
import 'mystery_cards.dart';
import 'rosary_launch.dart';
import 'prayer_box.dart';
import 'prayer_veil.dart';
import 'rosary_picture.dart';
import 'rosary_reader.dart';
import 'rosary_views.dart';
import 'sound_panel.dart';
import 'title_box.dart';
import 'view_render.dart';

part 'rosary_texts.dart';
part 'rosary_controls.dart';
part 'rosary_camera.dart';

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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  var steps = rosarySteps(); // rebuilt at Begin Rosary with the closing prayers switched on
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
  RosaryProgress? saved; // an unfinished rosary to continue (R23.16)
  RosaryLook? look;
  int at = 0, reveal = 4;
  double boxH = 0; // the prayer box, for the veil over the rosary under it
  double titleH = 0, cardH = 250; // cardH: the full mystery card, where a zoomed-out decade view starts
  double slimH = 90; // the small opening card: it alone sets the praying zoom (Jason: never fit the big card)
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
    RosaryProgressStore.load().then(
      (p) => mounted ? _set(() => saved = p) : null,
    );
    sound.addListener(_settingsChanged);
    WidgetsBinding.instance.addObserver(this);
    sound.addListener(_syncMedia);
    _wireMedia();
  }

  /// Settings show at once (mystery art, Jason 12-17); prayer switches count until those prayers begin (12-16).
  void _settingsChanged() {
    if (!sound.voiceOn && reader.on) {
      _toggleRead(); // Off: no voice, so nothing to pause
    }
    final want = rosarySteps(opening: sound.opening, optional: sound.closing);
    String ids(List<RosaryStep> l) => [for (final s in l) s.prayer].join();
    if (ids(want) == ids(steps)) return setState(() {});
    String head(List<RosaryStep> l) =>
        ids(l.takeWhile((s) => s.prayer != 'credo').toList());
    if (!choosing && head(want) != head(steps)) return; // already begun
    final closing = steps.indexWhere((s) => s.title == TitleKind.closing);
    if (closing >= 0 && at >= closing) {
      return; // already praying them: this rosary keeps its list
    }
    setState(() => steps = want);
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _syncMedia();
  }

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

  void _set(VoidCallback f) => setState(f);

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
    sound.removeListener(_settingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    sound.removeListener(_syncMedia);
    _unwireMedia();
    views.dispose();
    reader.dispose();
    fade.dispose();
    super.dispose();
  }

  /// Render the current view (and the opening, whose size sets the zoom) first, then the next step's view.
  void _prepare() {
    if (!_active) return; // never draw in the background (Android closes apps that work hard there)
    final v = step.view;
    final nxt = steps
        .skip(at + 1)
        .map((s) => s.view)
        .firstWhere((x) => x != v, orElse: () => v);
    // the view we are leaving stays while it zooms out and fades
    final hold = {nxt, ?from?.view, ?old?.view};
    views
        .ensure(v, keep: hold)
        .then((_) => views.ensure(nxt, keep: {v, ...hold}));
  }

  bool _active = true;
  AppLifecycleState _last = AppLifecycleState.resumed;
  bool _wasReading = false; // reading when muted: unmuting reads on
  String _mediaKey = '';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) {
      MediaSession.instance.reopen();
      _prepare();
    }
    // inactive -> hidden is leaving the app; paused -> hidden is coming back
    if (state == AppLifecycleState.hidden &&
        _last == AppLifecycleState.inactive) {
      _leftApp();
    }
    _last = state;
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
    _syncMedia();
    _saveProgress();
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
    setState(() {
      reader.on = !reader.on;
      if (reader.on) reader.muted = false;
    });
    reader.on ? _read() : reader.cancel();
    _syncMedia();
  }

  @override
  Widget build(BuildContext context) {
    // cards are out while the rosary zooms out for a new view (a)
    final pray = step.mode == RosaryMode.pray && phase == 0,
        title = phase == 1 ? null : _title();
    return Scaffold(
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        title: const ScreenTitle('Rosary'),
        actions: [
          if (!choosing) _muteButton(),
          // the rosary's own panel (reading, sound), then the app's Settings where it always is
          IconButton(
            key: const Key('rosary-sound'),
            tooltip: 'Rosary settings',
            icon: const Icon(Icons.tune),
            onPressed: _openSettings,
          ),
          SettingsIconButton(settings: widget.settings),
        ],
      ),
      body: LayoutBuilder(
        builder: (c, box) {
          final size = box.biggest;
          return Stack(
            children: [
              if (sound.art == MysteryArt.page && title?.picture != null)
                Positioned(
                  left: 12,
                  right: 12,
                  top: titleH + 14,
                  bottom: controlsH + 6,
                  child: PageWash(
                    asset: title!.picture!,
                    page: context.tokens.paper,
                  ),
                ),
              Positioned.fill(
                bottom: controlsH,
                child: _rosary(size, PictureLayer.under),
              ),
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
                              if (pray &&
                                  step.title == TitleKind.opening &&
                                  h > 0) {
                                slimH = h;
                              }
                            })
                          : null,
                      child: AnimatedSwitcher(
                        // at once while read (B04a), and always with the voice Off (Jason 2026-12-20)
                        duration: Duration(
                          milliseconds: reveal < 4 || !sound.voiceOn ? 0 : 300,
                        ),
                        child: title == null
                            ? const SizedBox(key: ValueKey('none'))
                            : TitleBox(
                                key: ValueKey('${title.name}$pray'),
                                info: title,
                                slim: pray && step.title != TitleKind.mystery,
                                reveal: reveal,
                                art: sound.art,
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: _prayer(pray)),
                    SizedBox(
                      height: controlsH,
                      child: choosing ? null : _controls(),
                    ), // no controls until Begin Rosary
                  ],
                ),
              ),
              // the bead's light shines over the prayer box (Jason 2026-12-20)
              if (!choosing)
                Positioned.fill(
                  bottom: controlsH,
                  child: IgnorePointer(
                    child: _rosary(size, PictureLayer.light),
                  ),
                ),
              // after the closing prayers: a new mystery set, pray again, or back to the Library
              if (at == steps.length - 1 && !choosing && phase == 0)
                _endChoices(),
              if (choosing && mysteries != null)
                Positioned.fill(
                  child: RosaryLaunch(
                    sound: sound,
                    onSettings: _openSettings,
                    mysteries: mysteries!,
                    group: group,
                    onPick: (g) => setState(() => group = g),
                    preset: views.preset,
                    onPreset: _setPreset,
                    dark: !(look?.light ?? false),
                    onOpening: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PrayerChoicesScreen.opening(sound),
                      ),
                    ),
                    onBegin: _begin,
                    onContinue: saved == null ? null : _continue,
                    onClosing: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PrayerChoicesScreen.closing(sound),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// The current view, and while it fades in, the previous one gliding to the new camera and fading out (B07).
  Widget _rosary(Size size, PictureLayer layer) {
    final f = from,
        early = phase == 1 && f != null; // still the old view, zooming out
    var view = early ? f.view : step.view, node = early ? f.node : step.node;
    final back = f ?? old; // the new view still drawing: stay on the one we came from, never a spinner
    if (views[view] == null && back != null && views[back.view] != null) {
      (view, node) = (back.view, back.node);
    }
    final l = views[view], parts = views.parts;
    if (l == null || parts == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final o = old,
        ol = o == null || early || o.view == view ? null : views[o.view];
    final t = ol == null ? 1.0 : Curves.easeInOut.transform(fade.value);
    // one picture, one hand: only the rosary crossfades while the hand glides on (Jason 2026-12-20)
    final pic = RosaryPicture(
      key: ValueKey('${views.preset}-${look?.light}'),
      layers: l,
      parts: parts,
      camera: _camera(size, view, node),
      node: node,
      dark: !(look?.light ?? false),
      pulse: at,
      from: ol,
      mix: t,
      layer: layer,
    );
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
          child: layer == PictureLayer.light
              ? pic
              : CustomPaint(foregroundPainter: _veil(size), child: pic),
        ),
      ),
    );
  }

  /// Where the prayer box sits over the rosary (the Column's padding, title and gap above it).
  PrayerVeil? _veil(Size size) => boxH <= 0
      ? null
      : PrayerVeil(
          Rect.fromLTWH(12, 18 + titleH, (size.width - 24) * 0.6, boxH),
        );

  void _boxHeight(double h) {
    if (h != boxH && mounted) setState(() => boxH = h);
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
}
