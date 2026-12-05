// A row of days under the Missal top bar; swipe to move a day at a time, tap to pick one
// (R22.13), under the month and year of its middle day (R1.5).

import 'package:flutter/material.dart';

import '../../domain/model.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';

/// Days either side of [today]; [selected] is on the active face, [today] on it faded.
class DayStrip extends StatefulWidget {
  const DayStrip({
    super.key,
    required this.today,
    required this.selected,
    required this.dayFor,
    required this.onPick,
  });

  final DateTime today;
  final DateTime selected;
  final CalendarDay? Function(DateTime) dayFor;
  final ValueChanged<DateTime> onPick;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  static const _span = 180, _w = 50.0;
  late final _scroll = ScrollController()..addListener(_onScroll);
  late final _middle = ValueNotifier<DateTime>(widget.selected);

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ];

  void _onScroll() {
    final view = _scroll.position.viewportDimension;
    _middle.value = _at(((_scroll.offset + view / 2) / _w).floor());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _middle.dispose();
    super.dispose();
  }

  DateTime _at(int i) => DateTime(
    widget.today.year,
    widget.today.month,
    widget.today.day + i - _span,
  );

  int _index(DateTime d) => d.difference(_at(0)).inHours ~/ 24;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(jump: true));
  }

  @override
  void didUpdateWidget(DayStrip old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _center();
  }

  void _center({bool jump = false}) {
    if (!_scroll.hasClients) return;
    final view = _scroll.position.viewportDimension;
    final x = _index(widget.selected) * _w - (view - _w) / 2;
    jump
        ? _scroll.jumpTo(x)
        : _scroll.animateTo(
            x,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ValueListenableBuilder(
        valueListenable: _middle,
        builder: (context, d, _) => Text(
          '${_months[d.month - 1]} ${d.year}',
          key: const Key('day-strip-month'),
          style: TextStyle(
            fontFamily: context.tokens.uiFont,
            fontSize: 12,
            color: context.tokens.muted,
          ),
        ),
      ),
      _strip(),
    ],
  );

  Widget _strip() => SizedBox(
    height: 62,
    child: Stack(
      children: [
        // The ends fade out (Jason).
        ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => const LinearGradient(
            stops: [0, .1, .9, 1],
            colors: [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
          ).createShader(r),
          child: ListView.builder(
            key: const Key('day-strip'),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            itemExtent: _w,
            itemCount: _span * 2 + 1,
            itemBuilder: (context, i) => _cell(context, _at(i)),
          ),
        ),
      ],
    ),
  );

  Widget _cell(BuildContext context, DateTime d) {
    final t = context.tokens;
    final m = context.material;
    final on = d == widget.selected;
    final isToday = d == widget.today;
    final day = widget.dayFor(d);
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final ink = on ? m.activeInk : t.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => widget.onPick(d),
        // Picked: the active face. Today: the same face, faded (Jason).
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (on || isToday)
              Opacity(
                opacity: on ? 1 : .4,
                child: ControlFace(
                  radius: 12,
                  colors: [m.activeHi, m.activeLo],
                  child: const SizedBox.expand(),
                ),
              ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  names[d.weekday - 1],
                  style: TextStyle(
                    fontFamily: t.uiFont,
                    fontSize: 11,
                    color: ink,
                  ),
                ),
                Text(
                  '${d.day}',
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 17,
                    fontWeight: d.weekday == 7 ? FontWeight.w700 : null,
                    color: ink,
                  ),
                ),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _dot(t, day?.color),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _dot(MissalTokens t, String? c) {
    final l = t.liturgical;
    return switch (c) {
      'violet' => l.violet,
      'rose' => l.rose,
      'red' => l.red,
      'black' => l.black,
      'white' || 'gold' => l.white,
      null => Colors.transparent,
      _ => l.green,
    };
  }
}
