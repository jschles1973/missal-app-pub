// The main menu, the app's first screen: Missal, Training, Library, Settings, About and Exit.
// Requirements R21.1-R21.10, design §6.2, task 9.8; mock-up 3 approved by Jason 2026-11-22.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/model.dart';
import '../../platform/pack_files.dart';
import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../../ui/theme/theme.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/settings_button.dart';
import '../about/about_screen.dart';
import '../library/library_screen.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';
import 'training_screen.dart';

/// The main menu (R21); every other screen is one level below it.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({
    super.key,
    required this.now,
    required this.packs,
    required this.settings,
    this.silence = const SilenceService(),
    this.exit = SystemNavigator.pop,
  });

  final DateTime Function() now;
  final Future<Packs> Function() packs;
  final Settings settings;
  final SilenceService silence;

  /// Closes the app (R21.7); tests pass their own.
  final Future<void> Function() exit;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  late final Future<Packs> _opening = widget.packs();
  Packs? _packs;

  Settings get _s => widget.settings;

  @override
  void initState() {
    super.initState();
    _opening.then((p) {
      if (mounted) setState(() => _packs = p);
    }, onError: (Object _) {});
  }

  DateTime get _today {
    final n = widget.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  // The packs are opened once here and shared, so the Today screen does not reopen them.
  void _openMissal() => _open(
    TodayScreen(
      now: widget.now,
      packs: () => _opening,
      settings: _s,
      silence: widget.silence,
    ),
  );

  void _openLibrary() =>
      _open(LibraryScreen(prayers: _packs!.core.prayers, settings: _s));

  void _openSettings() => _open(SettingsScreen(settings: _s, packs: _packs));

  void _openAbout() => _open(AboutScreen(packs: _packs!));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final CalendarDay? day = _packs?.core.day(_today, form: _s.form);
        return seasonal(
          context,
          _s,
          day?.color ?? '',
          Builder(builder: (context) => _page(context, day)),
        );
      },
    );
  }

  Widget _page(BuildContext context, CalendarDay? day) {
    final t = context.tokens;
    final ready = _packs != null;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(40, 48, 40, 32),
              children: [
                ExcludeSemantics(
                  child: Image.asset('assets/splash/chalice.png', height: 56),
                ),
                const SizedBox(height: 12),
                Text(
                  'MISSAL',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3,
                    color: t.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${TodayScreen.formatDate(_today)}\n${day?.titleEn ?? ''}',
                  key: const Key('menu-day'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 15,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 28),
                _button(t, 'Missal', _openMissal, main: true),
                _button(
                  t,
                  'Training',
                  () => _open(TrainingScreen(settings: _s)),
                ),
                _button(t, 'Library', ready ? _openLibrary : null),
                _button(t, 'Settings', _openSettings),
                _button(t, 'About', ready ? _openAbout : null),
                const SizedBox(height: 32),
                Center(
                  child: OutlinedButton(
                    key: const Key('menu-exit'),
                    onPressed: widget.exit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(160, 48),
                      foregroundColor: t.muted,
                      side: BorderSide(color: t.line),
                    ),
                    child: Text(
                      'Exit',
                      style: TextStyle(fontFamily: t.textFont, fontSize: 18),
                    ),
                  ),
                ),
              ],
            ),
            // Last, so it sits above the list and gets the tap.
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 12),
                child: SettingsIconButton(settings: _s, packs: _packs),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(
    MissalTokens t,
    String label,
    VoidCallback? onTap, {
    bool main = false,
  }) {
    final text = Text(
      label,
      style: TextStyle(fontFamily: t.textFont, fontSize: 21),
    );
    final key = Key('menu-${label.toLowerCase()}');
    final m = context.material;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: RaisedSurface(
            key: key,
            role: main ? SurfaceRole.action : SurfaceRole.control,
            onTap: onTap,
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Center(
              child: DefaultTextStyle.merge(
                style: TextStyle(color: main ? m.actionInk : m.controlInk),
                child: text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
