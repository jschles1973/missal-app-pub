import '../platform/silence.dart';
import 'settings.dart';

/// Sends the auto-silence mode and times to the phone whenever they change (R8.5).
class AutoSilence {
  AutoSilence(this.settings, [this.service = const SilenceService()]);

  final Settings settings;
  final SilenceService service;
  SilenceMode? _mode;
  String? _rules;

  /// Syncs now (at launch) and after every change to Settings.
  Future<void> start() async {
    settings.addListener(_sync);
    await _sync();
  }

  Future<void> _sync() async {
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
}
