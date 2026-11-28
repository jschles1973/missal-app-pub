import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../domain/assembler.dart';
import '../../domain/model.dart';
import '../../domain/voice_marks.dart';
import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/background.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/grab_region.dart';
import '../../ui/widgets/hairline.dart';
import '../../ui/widgets/icons.dart';
import '../../ui/widgets/sanctuary.dart';
import '../../ui/widgets/sound_button.dart';
import '../settings/settings_screen.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/top_bar.dart';
import '../../ui/widgets/text_size_button.dart';

part 'mass_rows.dart';
part 'mass_diagram.dart';
part 'mass_title_card.dart';
part 'mass_widgets.dart';

/// The Mass screen (tasks 3.2, 3.4 to 3.7); see README.md in this folder.
class MassScreen extends StatefulWidget {
  const MassScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.dateLine,
    required this.mass,
    required this.settings,
    this.silence = const SilenceService(),
    this.now = DateTime.now,
  });

  /// Auto-silence on the phone (R8.7–R8.9).
  final SilenceService silence;

  /// The clock, for the status line's times.
  final DateTime Function() now;

  final String title;
  final String subtitle;
  final String dateLine;
  final Mass mass;

  /// Text size, reading line, Latin display, keep the screen on (R10.5).
  final Settings settings;

  /// Where the reading line starts, as a fraction of the text area's height.
  static const readingLine = 0.28;

  @override
  State<MassScreen> createState() => _MassScreenState();
}

class _MassScreenState extends State<MassScreen> {
  final _list = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  final _railKeys = <int, GlobalKey>{};
  var _rows = <_Row>[];
  var _firstRowOf = <int>[]; // section -> its header row
  var _pos = <String>[]; // row -> diagram position
  var _up = <Posture>[]; // row -> your posture
  var _icon = <int, String>{}; // row -> its voice icon, where the mode changes
  var _allAt = <int>{}; // rows whose ALL label shows
  var _skipped = <int>{}; // parts a pick leaves out (no rail chip)
  var _postureAt = <int>{}; // heads whose posture tag shows: where it changes
  int _current = -1;
  bool _inText = false; // the rows hold diagrams in the text
  Offset? _diagAt; // where the floating diagram was dragged to
  // A diagram drag docks or floats it live; see README.md (Jason).
  int? _dragPointer;
  Offset _grab = Offset.zero; // where the finger holds the box
  bool? _liveDocked; // during a drag: in the card, or floating
  final _headerKey = GlobalKey();

  /// Where the diagram is now: the setting, or where a drag has it.
  DiagramMode get _diagMode {
    final set = widget.settings.diagram;
    final live = _liveDocked;
    if (live == null) return set;
    if (live) return DiagramMode.top;
    return widget.settings.diagramSee ? DiagramMode.see : DiagramMode.float;
  }

  final _textArea = GlobalKey();
  bool _diagMin = false;
  bool _cardOpen = true; // the title card, shown or pushed up (Jason)

  /// Where the reading line is (Settings keeps it between Masses).
  double get _line => widget.settings.lineAt;
  int _section = 0;

  /// The last row of any kind at the reading line; the diagram and rail follow it.
  int _at = -1;

  @override
  void initState() {
    super.initState();
    _build();
    _positions.itemPositions.addListener(_onScroll);
    widget.settings.addListener(_onSettings);
    _wake = widget.settings.keepScreenOn;
    if (_wake) WakelockPlus.enable().catchError((_) {});
  }

  /// The rows of the Mass, with each choice's picked option.
  void _build() {
    _rows = [const _Top()];
    _firstRowOf = [];
    _pos = [''];
    _up = [Posture.stand];
    _icon = {};
    _inText = widget.settings.diagram == DiagramMode.inText;
    String? saved(String g) => widget.settings.picks[g];
    _skipped = skippedParts(widget.mass, saved);
    final flat = flatten(widget.mass, saved);
    final diagrams = _inText ? diagramPoints(flat) : const <int>{};
    for (var k = 0; k < flat.length; k++) {
      final r = flat[k];
      switch (r) {
        case RiteRow():
          _rows.add(_Rite(r.section, r.name));
        case HeadRow():
          // A part left out (skippedParts) leads to the next part's heading.
          while (_firstRowOf.length <= r.section) {
            _firstRowOf.add(_rows.length);
          }
          _rows.add(_Head(r.section, r.s));
        case ChoiceRow():
          _rows.add(_ChoiceRow(r.section, r.choice, r.picked));
        case ItemRow():
          if (diagrams.contains(k)) {
            _rows.add(_Diagram(r.section, r.pos, r.up));
            _pos.add(r.pos);
            _up.add(r.up);
          }
          _rows.add(_ItemRow(r.section, r.item));
      }
      _pos.add(r.pos);
      _up.add(r.up);
    }
    if (_rows.length > 1) {
      _pos[0] = _pos[1];
      _up[0] = _up[1];
    }
    _rows.add(const _End());
    _pos.add(_pos.last);
    _up.add(_up.last);
    final sections = widget.mass.sections;
    // Voice icons: see voiceIcons.
    _icon = voiceIcons({
      for (var k = 0; k < _rows.length; k++)
        if (_rows[k] is _Head)
          k: null
        else if (_rows[k] case _ItemRow(item: final Line l))
          k: (l.who, _voiceKey(l, sections[_rows[k].section].name)),
    });
    _allAt = allLabels({
      for (var k = 0; k < _rows.length; k++)
        if (_rows[k] is _Head)
          k: null
        else if (_rows[k] case _ItemRow(item: final Line l))
          k: l.who,
    });
    Posture? posture;
    _postureAt = {};
    for (var k = 0; k < _rows.length; k++) {
      if (_rows[k] case _Head(:final s) when s.posture != posture) {
        _postureAt.add(k);
        posture = s.posture;
      }
    }
  }

  String _voiceKey(Line l, String section) =>
      widget.mass.form == 'OF' && saidOrSung(section, l)
      ? 'either'
      : l.voice.name;

  /// The Mass and the place in it, for the feedback email.
  String _where() {
    final w = widget;
    final out = ['${w.title} · ${w.subtitle} · ${w.dateLine}'];
    final at = _current >= 0 ? _current : _at;
    if (at >= 0 && at < _rows.length) {
      final r = _rows[at];
      final part = w.mass.sections.isEmpty
          ? ''
          : w.mass.sections[r.section].name;
      final line = r is _ItemRow ? ' (line ${r.item.id})' : '';
      out.add('At: $part$line');
    }
    return out.join('\n');
  }

  /// Shows [key] for [c] in place, without moving the chips, and remembers it (R3.13).
  void _choose(Choice c, String key) {
    final at = _rows.indexWhere((r) => r is _ChoiceRow && r.choice == c);
    final edge = _positions.itemPositions.value
        .where((p) => p.index == at)
        .firstOrNull
        ?.itemLeadingEdge;
    widget.settings.pick(c.group, key);
    setState(_build);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_list.isAttached || edge == null) return;
      _list.jumpTo(index: at, alignment: edge);
    });
  }

  @override
  void dispose() {
    // Save the floating diagram's spot as it is now, for next time.
    if (_diagMode == DiagramMode.float || _diagMode == DiagramMode.see) {
      _saveDiagramAt();
    }
    _positions.itemPositions.removeListener(_onScroll);
    widget.settings.removeListener(_onSettings);
    if (_wake) WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  bool _wake = false;

  /// Settings changes show at once and keep the current line on the reading line.
  void _onSettings() {
    if (!mounted) return;
    final want = widget.settings.keepScreenOn;
    if (want != _wake) {
      _wake = want;
      (want ? WakelockPlus.enable() : WakelockPlus.disable()).catchError(
        (_) {},
      );
    }
    var keep = _current;
    if ((widget.settings.diagram == DiagramMode.inText) != _inText) {
      // Diagrams join or leave the text: keep the same line on the line.
      final item = keep >= 0 && _rows[keep] is _ItemRow
          ? (_rows[keep] as _ItemRow).item
          : null;
      _build();
      keep = item == null
          ? keep.clamp(-1, _rows.length - 1)
          : _rows.indexWhere((r) => r is _ItemRow && r.item == item);
      _current = keep;
      _at = keep;
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (keep >= 0 && _list.isAttached) {
        _list.jumpTo(index: keep, alignment: _line);
      }
    });
  }

  /// The current line: the last line or bell whose top has reached the reading line.
  void _onScroll() {
    var best = -1;
    for (final p in _positions.itemPositions.value) {
      final r = _rows[p.index];
      if (r is _ItemRow &&
          r.tick &&
          p.itemLeadingEdge <= _line + 0.005 &&
          p.index > best) {
        best = p.index;
      }
    }
    if (best == -1) {
      // No line has reached the reading line yet: take the one before the screen, or the first.
      final top = _positions.itemPositions.value.fold<int?>(
        null,
        (m, p) => m == null || p.index < m ? p.index : m,
      );
      if (top != null) {
        best = _rows.lastIndexWhere((r) => r is _ItemRow && r.tick, top);
      }
      if (best == -1) best = _rows.indexWhere((r) => r is _ItemRow && r.tick);
    }
    var at = -1;
    for (final p in _positions.itemPositions.value) {
      if (p.itemLeadingEdge <= _line + 0.005 && p.index > at) {
        at = p.index;
      }
    }
    if (at == -1) at = 0;
    final section = _rows[at] is _End
        ? widget.mass.sections.length - 1
        : _rows[at].section;
    if (best != _current || at != _at) {
      final moved = section != _section;
      setState(() {
        _current = best;
        _at = at;
        _section = section;
      });
      if (!moved) return;
      final key = _railKeys[section];
      if (key?.currentContext != null) {
        Scrollable.ensureVisible(
          key!.currentContext!,
          alignment: 0.3,
          duration: const Duration(milliseconds: 200),
        );
      }
    }
  }

  Size? _room;

  /// Room at the top right for the up and down buttons.
  static const _jumpsHeight = 40.0;

  // setState for the extensions in the part files, which may not call it.
  void _update(VoidCallback f) => setState(f);

  /// The chosen text size over the theme's, for the labels around the text (Jason).
  double get _fontScale =>
      (widget.settings.textSize ?? context.tokens.textSize) /
      context.tokens.textSize;

  /// The diagram starts larger and grows nearly with the text, up to 85% of the width (Jason).
  double get _diagScale => (1.3 * (1 + (_fontScale - 1) * 0.8)).clamp(
    1.0,
    math.max(1.0, MediaQuery.sizeOf(context).width * 0.85 / sanctuaryBoxWidth),
  );

  /// [child] with its text scaled to the chosen text size.
  Widget _scaled(Widget child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(
        MediaQuery.textScalerOf(context).scale(1) * _fontScale,
      ),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final size = widget.settings.textSize ?? t.textSize;
    // Texture only behind the long text, but Parchment keeps its paper (R22.11).
    return ThemedBackground(ornaments: false, child: _scaffold(t, size));
  }

  Widget _scaffold(MissalTokens t, double size) {
    return Scaffold(
      // Follows a diagram drag across the title card and the text.
      body: MouseDragScroll(
        child: Listener(
          onPointerMove: _dragMove,
          onPointerUp: _dragEnd,
          onPointerCancel: _dragEnd,
          child: Column(
            children: [
              _header(t, size),
              _rail(t),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final h = box.maxHeight;
                    return Stack(
                      key: _textArea,
                      children: [
                        GrabRegion(
                          // The scroll bars start below the up and down buttons.
                          child: MediaQuery(
                            data: MediaQuery.of(context).copyWith(
                              padding: MediaQuery.paddingOf(context)
                                  .copyWith(top: _jumpsHeight),
                            ),
                            child: ScrollablePositionedList.builder(
                              key: const Key('mass-list'),
                              itemScrollController: _list,
                              itemPositionsListener: _positions,
                              // The end of the Mass clears the navigation bar.
                              padding: EdgeInsets.only(
                                bottom: MediaQuery.viewPaddingOf(context)
                                    .bottom,
                              ),
                              itemCount: _rows.length,
                              itemBuilder: (context, i) =>
                                  _row(t, size, i, _rows[i], h),
                            ),
                          ),
                        ),
                        // The scroll bar keeps the arrow (Jason).
                        const Positioned(
                          top: _jumpsHeight,
                          bottom: 0,
                          right: 0,
                          width: 16,
                          child: ArrowStrip(),
                        ),
                        if (widget.settings.readingLine)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: h * _line - 14,
                            height: 28,
                            child: Row(
                              children: [
                                _handle(t, h, const Key('line-handle-left')),
                                Expanded(
                                  child: IgnorePointer(
                                    child: Center(
                                      child: _ReadingLine(color: t.accent),
                                    ),
                                  ),
                                ),
                                _handle(t, h, const Key('line-handle-right')),
                              ],
                            ),
                          ),
                        _sectionJumps(),
                        _diagram(t, box),
                        _buttons(t),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
