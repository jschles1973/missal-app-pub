// Settings > Mute Phone: the three modes and the Do Not Disturb warning (R8.1, R8.12).

import 'package:flutter/material.dart';

import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/mute_news.dart';

import 'schedule_screen.dart';
import 'silence_text.dart';

class SilenceSettings extends StatefulWidget {
  const SilenceSettings({
    super.key,
    required this.settings,
    this.service = const SilenceService(),
  });

  final Settings settings;
  final SilenceService service;

  @override
  State<SilenceSettings> createState() => _SilenceSettingsState();
}

class _SilenceSettingsState extends State<SilenceSettings>
    with WidgetsBindingObserver {
  SilenceStatus? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_onSettings);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settings.removeListener(_onSettings);
    super.dispose();
  }

  // Settings opened from the main menu has no Missal card beneath, so it shows the news itself.
  void _onSettings() {
    if (mounted) showForcedNotice(context, widget.settings, widget.service);
  }

  /// Back from the phone's settings page: access may have been granted.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final st = await widget.service.status();
    if (mounted) setState(() => _status = st);
  }

  static const _modes = {
    SilenceMode.off: ('Off', 'Your phone\u2019s own sound settings.'),
    SilenceMode.on: (
      'On',
      'Silent until you turn it off, even with the app closed. The sound '
          'button on the Mass screen does the same.',
    ),
    SilenceMode.scheduled: (
      'Scheduled',
      'Silent during the times you set, even with the app closed.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final s = widget.settings;
    final st = _status;
    // The Linux test build has no phone to mute, so it says so instead of asking for access.
    final desktop = identical(st, SilenceStatus.unsupported);
    final denied =
        s.silenceMode != SilenceMode.off &&
        st != null &&
        !st.access &&
        !desktop;
    final scheduled = s.silenceMode == SilenceMode.scheduled;
    final quiet = scheduled && st != null && st.access && !st.notifications;
    final late = scheduled && st != null && st.access && !st.exactAlarms;
    return Column(
      children: [
        RadioGroup<SilenceMode>(
          groupValue: s.silenceMode,
          onChanged: (v) {
            if (v != null) s.update((x) => x.silenceMode = v);
          },
          child: Column(
            children: [
              for (final e in _modes.entries)
                RadioListTile<SilenceMode>(
                  key: Key('silence-${e.key.name}'),
                  value: e.key,
                  title: Text(e.value.$1),
                  subtitle: Text(e.value.$2),
                ),
            ],
          ),
        ),
        // The times are kept whatever the mode (R8.10).
        ...[
          const Divider(height: 1),
          ListTile(
            key: const Key('edit-schedule'),
            leading: const Icon(Icons.schedule),
            title: const Text('Times'),
            subtitle: Text(scheduleSummary(s.silenceRules)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ScheduleScreen(settings: s),
              ),
            ),
          ),
        ],
        if (desktop && s.silenceMode != SilenceMode.off)
          Padding(
            key: const Key('silence-desktop'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              'Mute Phone works on Android phones; this computer is not muted.',
              style: TextStyle(color: t.muted, fontSize: 14),
            ),
          ),
        if (denied)
          _warn(
            t,
            const Key('silence-access'),
            'Missal needs Do Not Disturb access to silence the phone. Tap '
                'below, find Missal in the list, and turn it on.',
            'Open Do Not Disturb access',
            widget.service.openAccess,
          ),
        if (late)
          _warn(
            t,
            const Key('silence-alarms'),
            'Without "Alarms and reminders" the phone may silence and '
                'restore a few minutes late. Tap below and allow it for '
                'Missal.',
            'Open Alarms and reminders',
            widget.service.openAlarms,
          ),
        if (quiet)
          _warn(
            t,
            const Key('silence-notifications'),
            'Notifications are off, so you won\u2019t be told when a '
                'scheduled time begins and ends. Silencing still works.',
            'Allow notifications',
            widget.service.askNotifications,
          ),
      ],
    );
  }

  Widget _warn(
    MissalTokens t,
    Key key,
    String text,
    String button,
    Future<bool> Function() open,
  ) => Container(
    key: key,
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: t.highlight,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: TextStyle(color: t.ink, fontSize: 14)),
        const SizedBox(height: 6),
        FilledButton.tonal(
          onPressed: () async {
            if (!await open() && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Open the phone’s Settings, then Notifications > '
                    'Do Not Disturb, and allow Missal.',
                  ),
                ),
              );
            }
          },
          child: Text(button),
        ),
      ],
    ),
  );
}
