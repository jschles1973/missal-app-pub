import 'dart:async';

import 'package:flutter/material.dart';

import 'square_icon_button.dart';

import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../../features/silence/schedule_screen.dart';
import '../../features/silence/silence_text.dart' show clockText;
import '../theme/tokens.dart';

/// The thin auto-silence status line (R8.7); its wording is in lib/ui/README.md.
class SilenceStatusLine extends StatefulWidget {
  const SilenceStatusLine({
    super.key,
    required this.settings,
    this.service = const SilenceService(),
    this.now = DateTime.now,
    this.opensSchedule = false,
    this.color,
  });

  /// The text's color on a themed card, in place of the page's muted color.
  final Color? color;

  /// A tap opens the schedule (R8.14); off on the Mass screen, so nothing interrupts Mass.
  final bool opensSchedule;

  final Settings settings;
  final SilenceService service;
  final DateTime Function() now;

  @override
  State<SilenceStatusLine> createState() => _SilenceStatusLineState();
}

class _SilenceStatusLineState extends State<SilenceStatusLine>
    with WidgetsBindingObserver {
  SilenceStatus? _sound;
  Timer? _timer;
  Timer? _soon;

  /// The last start or end said in a pop-up, shared by every status line.
  static bool? _announced;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_onSettings);
    _refresh();
    // A scheduled time can start or end while the screen is open.
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settings.removeListener(_onSettings);
    _timer?.cancel();
    _soon?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back in the app: no pop-up for what happened meanwhile (Jason); the shade has it.
    if (state == AppLifecycleState.resumed) _refresh(quiet: true);
  }

  // The phone hears of a change first, so look again a moment later.
  void _onSettings() {
    if (!mounted) return;
    setState(() {});
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 50), _refresh);
  }

  Future<void> _refresh({bool quiet = false}) async {
    final st = await widget.service.status();
    if (!mounted) return;
    final was = _sound;
    setState(() => _sound = st);
    // Only a scheduled change seen in the app gets a pop-up, from the first line to see it.
    final life = WidgetsBinding.instance.lifecycleState;
    final inFront = life == null || life == AppLifecycleState.resumed;
    if (was == null) {
      _announced = st.silenced;
    } else if (was.silenced != st.silenced) {
      if (!quiet &&
          inFront &&
          _announced != st.silenced &&
          widget.settings.silenceMode == SilenceMode.scheduled) {
        _announce(st.silenced);
      }
      _announced = st.silenced;
    }
  }

  /// The pop-up showing now; a new one replaces it, so they never pile up (Jason).
  static BuildContext? _open;

  void _announce(bool silenced) {
    final old = _open;
    if (old != null && old.mounted) Navigator.of(old).pop();
    showDialog<void>(
      context: context,
      builder: (context) {
        _open = context;
        return AlertDialog(
          key: const Key('schedule-news'),
          title: Text(
            silenced ? 'Scheduled silence started' : 'Scheduled silence ended',
          ),
          content: Text(
            silenced
                ? 'Your phone is silenced until the scheduled time ends.'
                : 'Your phone’s sound settings are back to how they were.',
          ),
          actions: [
            FilledButton(
              key: const Key('schedule-news-ok'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    ).whenComplete(() {
      if (_open != null && !_open!.mounted) _open = null;
    });
  }

  String get _text {
    final s = widget.settings;
    final now = widget.now();
    final scheduled =
        s.silenceMode == SilenceMode.scheduled && s.silenceRules.isNotEmpty;
    if (_sound?.silenced ?? false) {
      final span = scheduled ? scheduledNow(s.silenceRules, now) : null;
      return span == null
          ? 'Phone currently silenced'
          : 'Phone currently silenced\n${_range(span)}';
    }
    if (!scheduled) return 'No scheduled silence';
    final next = nextScheduledSpan(s.silenceRules, now);
    if (next == null) return 'No scheduled silence';
    final start = next.$1;
    final day = DateUtils.isSameDay(start, now)
        ? 'today'
        : _days[start.weekday % 7];
    return 'Next scheduled silence $day,\n${_range(next)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final silenced = _sound?.silenced ?? false;
    final onCard = widget.opensSchedule;
    final label = Text(
      _text,
      key: const Key('silence-status'),
      textAlign: onCard ? TextAlign.start : TextAlign.end,
      // On the Missal card it matches the date line above it (Jason, 2026-11-28).
      style: TextStyle(
        fontFamily: onCard ? t.textFont : t.uiFont,
        fontSize: onCard ? 14 : 11,
        height: 1.2,
        fontWeight: silenced ? FontWeight.w700 : FontWeight.w400,
        color: widget.color ?? (silenced ? t.accent : t.muted),
      ),
    );
    if (!onCard) return label;
    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScheduleScreen(settings: widget.settings),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: GestureDetector(
            key: const Key('silence-status-tap'),
            behavior: HitTestBehavior.opaque,
            onTap: open,
            // The text's tap area is 48 tall, like the button beside it (R10.1).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Align(alignment: Alignment.centerLeft, child: label),
            ),
          ),
        ),
        const SizedBox(width: 2),
        SquareIconButton(
          key: const Key('silence-schedule'),
          icon: Icons.edit_calendar_outlined,
          tooltip: 'Change the silence schedule',
          onTap: open,
          size: 30,
        ),
      ],
    );
  }
}

const _days = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "9:00 AM\u201310:30 AM", with no-break spaces and word joiners so it never breaks inside.
String _range((DateTime, DateTime) span) =>
    '${_clock(span.$1)}\u2060\u2013\u2060${_clock(span.$2)}';

String _clock(DateTime d) => clockText(_hhmm(d)).replaceAll(' ', '\u00a0');
