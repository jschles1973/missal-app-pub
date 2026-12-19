import 'dart:async';

import 'package:flutter/material.dart';

import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../theme/tokens.dart';

/// The Mass screen's sound button (R8.7–R8.9); see lib/ui/README.md.
class SoundButton extends StatefulWidget {
  const SoundButton({
    super.key,
    required this.settings,
    this.service = const SilenceService(),
  });

  final Settings settings;
  final SilenceService service;

  @override
  State<SoundButton> createState() => _SoundButtonState();
}

class _SoundButtonState extends State<SoundButton> with WidgetsBindingObserver {
  SilenceStatus? _sound;
  late SilenceMode _mode = widget.settings.silenceMode;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_onSettings);
    _refresh();
    // A scheduled time can start or end while the screen is open; in the background it waits for the return.
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      final away = switch (WidgetsBinding.instance.lifecycleState) {
        AppLifecycleState.hidden || AppLifecycleState.paused => true,
        _ => false,
      };
      if (!away) _refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settings.removeListener(_onSettings);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  /// The mode changed elsewhere: show it at once.
  void _onSettings() {
    final mode = widget.settings.silenceMode;
    if (mode == _mode) return;
    _mode = mode;
    widget.service.setMode(mode.name).then((_) => _refresh());
  }

  Future<void> _refresh() async {
    final st = await widget.service.status();
    if (!mounted) return;
    setState(() => _sound = st);
  }

  Future<void> _toggle() async {
    final s = widget.settings;
    final st = await widget.service.status();
    if (!mounted) return;
    if (identical(st, SilenceStatus.unsupported)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Auto-silence works on Android phones.')),
      );
      return;
    }
    if (st.silenced) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('sound-confirm'),
          title: const Text('Turn on the sound?'),
          content: const Text(
            'Your phone’s sound settings go back to how they were '
            'before it was silenced.',
          ),
          actions: [
            TextButton(
              key: const Key('sound-cancel'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('sound-on'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Turn on sound'),
            ),
          ],
        ),
      );
      if (yes != true) return;
      _mode = SilenceMode.off;
      await widget.service.setMode(SilenceMode.off.name);
      s.update((x) => x.silenceMode = SilenceMode.off);
    } else {
      final was = s.silenceMode;
      if (await widget.service.setMode(SilenceMode.on.name)) {
        _mode = SilenceMode.on;
        s.update((x) => x.silenceMode = SilenceMode.on);
      } else {
        await widget.service.setMode(was.name);
        _denied();
      }
    }
    await _refresh();
  }

  /// The phone refused (R8.12): say why, with a way to grant access.
  void _denied() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('silence-denied'),
        content: const Text(
          'The phone has not let Missal silence it. Allow Missal in the '
          'phone’s Do Not Disturb access, then tap the sound button again.',
        ),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () => widget.service.openAccess(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final silenced = _sound?.silenced ?? false;
    final bySchedule =
        silenced && widget.settings.silenceMode == SilenceMode.scheduled;
    final tip = !silenced
        ? 'Sound is on. Tap to silence the phone.'
        : bySchedule
        ? 'Silenced by your schedule. Tap to turn the sound on.'
        : 'Phone silenced. Tap to turn the sound on.';
    return Semantics(
      button: true,
      label: tip,
      onTap: _toggle,
      excludeSemantics: true,
      child: Tooltip(
        message: tip,
        // An icon only, like the back arrow and the gear beside it (Jason).
        child: IconButton(
          key: const Key('sound-button'),
          onPressed: _toggle,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                silenced ? Icons.volume_off_outlined : Icons.volume_up_outlined,
                color: silenced ? t.accent : t.ink,
              ),
              if (bySchedule)
                Positioned(
                  right: -6,
                  bottom: -4,
                  child: Container(
                    key: const Key('sound-schedule-badge'),
                    decoration: BoxDecoration(
                      color: t.chrome,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.schedule, size: 13, color: t.accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
