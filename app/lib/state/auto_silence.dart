// Keeps the phone in step with Settings and runs the Mute Phone check (R8.5, R8.15–R8.17).

import 'package:flutter/widgets.dart';

import '../domain/mute_check.dart';
import '../platform/silence.dart';
import 'settings.dart';

/// Sends the mode and times to the phone, and forces Off when permission is missing.
class AutoSilence with WidgetsBindingObserver {
  AutoSilence(this.settings, [this.service = const SilenceService()]);

  final Settings settings;
  final SilenceService service;
  final DateTime Function() now = DateTime.now;
  SilenceMode? _mode;
  String? _rules;

  /// Checks now (at launch), after every change to Settings, and on return to the app (R8.16).
  Future<void> start() async {
    settings.addListener(_sync);
    WidgetsBinding.instance.addObserver(this);
    await _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  Future<void> _sync() async {
    if (await _check()) return; // the forced change runs _sync again
    final mode = settings.silenceMode;
    final rules = [for (final r in settings.silenceRules) r.toJson()]
        .toString();
    if (rules != _rules) {
      _rules = rules;
      await service.setRules(settings.silenceRules);
    }
    if (mode != _mode) {
      _mode = mode;
      await service.setMode(mode.name);
    }
  }

  /// Forces Off without permission; true if it changed Settings (R8.17).
  Future<bool> _check() async {
    final st = await service.status();
    final s = settings;
    if (st.access || s.silenceMode == SilenceMode.off) {
      // Permission back: the mode the user chose returns (R8.17, Jason 2026-12-05).
      final back = s.muteForcedFrom;
      if (st.access && back != null) {
        s.update((x) {
          if (x.silenceMode == SilenceMode.off) x.silenceMode = back;
          x.muteForcedFrom = null;
        });
        return true;
      }
      return false;
    }
    // Off Android nothing can be muted, so nothing is forced (desktop, tests).
    if (identical(st, SilenceStatus.unsupported)) return false;
    final from = s.silenceMode;
    final running = scheduledNow(s.silenceRules, now()) != null;
    s.update((x) {
      x.silenceMode = SilenceMode.off;
      x.muteForcedFrom = from;
      x.forcedNotice = forcedPopup(
        MuteMode.values.byName(from.name),
        runningNow: running,
      );
    });
    return true;
  }
}
