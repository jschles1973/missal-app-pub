import 'dart:async';

import 'package:flutter/material.dart';

import 'square_icon_button.dart';
import 'surface/raised.dart';
import '../theme/materials.dart';
import '../../domain/mute_check.dart';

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
    _forcedNotice();
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 50), _refresh);
  }

  Future<void> _refresh({bool quiet = false}) async {
    final st = await widget.service.status();
    if (!mounted) return;
    final was = _sound;
    setState(() => _sound = st);
    _forcedNotice();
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

  /// "Mute forced off" when the app turned the mode Off for want of permission (R8.17).
  void _forcedNotice() {
    if (!widget.settings.forcedNotice) return;
    widget.settings.forcedNotice = false;
    _show(
      'Mute forced off',
      'Missal no longer has permission to mute your phone, so Mute Phone is '
          'now Off. Your times are kept.',
    );
  }

  /// The pop-up showing now; a new one replaces it, so they never pile up (Jason).
  static BuildContext? _open;

  void _announce(bool silenced) => _show(
    silenced ? 'Scheduled silence started' : 'Scheduled silence ended',
    silenced
        ? 'Your phone is silenced until the scheduled time ends.'
        : 'Your phone\u2019s sound settings are back to how they were.',
  );

  void _show(String title, String body) {
    final old = _open;
    if (old != null && old.mounted) Navigator.of(old).pop();
    showDialog<void>(
      context: context,
      builder: (context) {
        _open = context;
        return AlertDialog(
          key: const Key('schedule-news'),
          title: Text(title),
          content: Text(body),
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

  MuteView get _view {
    final s = widget.settings;
    final now = widget.now();
    return decideMute(
      access: _sound?.access ?? true,
      mode: MuteMode.values.byName(s.silenceMode.name),
      runningNow: scheduledNow(s.silenceRules, now) != null,
      hasNext: nextScheduledSpan(s.silenceRules, now) != null,
      forcedFrom: s.muteForcedFrom == null
          ? null
          : MuteMode.values.byName(s.muteForcedFrom!.name),
    );
  }

  /// The words for each message of R8.19, two lines at most.
  String _words(MuteMessage m) {
    final now = widget.now();
    switch (m) {
      case MuteMessage.muteOn:
        return 'Mute is On';
      case MuteMessage.mutedNow:
        return 'Mute is scheduled\nPhone is muted now';
      case MuteMessage.scheduledNext:
        final next = nextScheduledSpan(widget.settings.silenceRules, now)!;
        final day = DateUtils.isSameDay(next.$1, now)
            ? 'today'
            : _days[next.$1.weekday % 7];
        return 'Mute is scheduled\nNext: $day ${_range(next)}';
      case MuteMessage.noTimes:
        return 'No scheduled mute times';
      case MuteMessage.ignoredNow:
        return '\u26a0 Scheduled mute ignored';
      case MuteMessage.ignoredNext:
        return 'Mute schedule ignored';
      case MuteMessage.muteOff:
        return 'Mute is Off';
      case MuteMessage.failedNow:
        return '\u26a0 Scheduled mute failed';
      case MuteMessage.futureOff:
        return '\u26a0 Future mute schedule off';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final silenced = _sound?.silenced ?? false;
    final onCard = widget.opensSchedule;
    final view = _view;
    final label = Text(
      _words(view.message),
      key: const Key('silence-status'),
      textAlign: onCard ? TextAlign.start : TextAlign.end,
      // On the Missal card it matches the date line above it (Jason, 2026-11-28).
      style: TextStyle(
        fontFamily: onCard ? t.textFont : t.uiFont,
        fontSize: onCard ? 14 : 11,
        height: 1.2,
        fontWeight: silenced ? FontWeight.w700 : FontWeight.w400,
        color: switch (view.tone) {
          MuteTone.warning => t.warning,
          MuteTone.caution => t.caution,
          MuteTone.plain => widget.color ?? (silenced ? t.accent : t.muted),
        },
      ),
    );
    if (!onCard) return label;
    final VoidCallback act = switch (view.button) {
      MuteButton.schedule => () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScheduleScreen(settings: widget.settings),
        ),
      ),
      MuteButton.turnOn => () => widget.settings.update(
        (x) => x.silenceMode = SilenceMode.scheduled,
      ),
      MuteButton.allow => widget.service.openAccess,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: GestureDetector(
            key: const Key('silence-status-tap'),
            behavior: HitTestBehavior.opaque,
            onTap: act,
            // The text's tap area is 48 tall, like the button beside it (R10.1).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Align(alignment: Alignment.centerLeft, child: label),
            ),
          ),
        ),
        const SizedBox(width: 2),
        switch (view.button) {
          MuteButton.schedule => SquareIconButton(
            key: const Key('silence-schedule'),
            icon: Icons.edit_calendar_outlined,
            tooltip: 'Change the mute schedule',
            onTap: act,
            size: 30,
          ),
          MuteButton.turnOn => _WordButton(
            key: const Key('mute-turn-on'),
            word: 'Turn on',
            spoken: 'Turn on the mute schedule',
            onTap: act,
          ),
          MuteButton.allow => _WordButton(
            key: const Key('mute-allow'),
            word: 'Allow',
            spoken: 'Allow Missal to mute the phone',
            onTap: act,
          ),
        },
      ],
    );
  }
}

/// A short word on the style's control face (R8.20; Jason chose words over icons).
class _WordButton extends StatelessWidget {
  const _WordButton({
    super.key,
    required this.word,
    required this.spoken,
    required this.onTap,
  });

  final String word;
  final String spoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: spoken,
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Center(
          child: ControlFace(
            radius: 8,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                word,
                style: TextStyle(
                  fontFamily: context.tokens.uiFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.material.controlInk,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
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
