import 'package:flutter/material.dart';

import 'platform/pack_files.dart';
import 'state/settings.dart';
import 'features/menu/main_menu_screen.dart';
import 'ui/widgets/home_button.dart';
import 'ui/splash/splash.dart';
import 'ui/theme/theme.dart';
import 'ui/theme/materials.dart';

class MissalApp extends StatelessWidget {
  MissalApp({
    super.key,
    this.now,
    this.packs,
    Settings? settings,
    this.splash = false,
  }) : settings = settings ?? Settings.memory();

  /// Fixed clock for tests; null means the real time.
  final DateTime Function()? now;

  /// Opens the content packs; null means the packs bundled in the app.
  final Future<Packs> Function()? packs;

  final Settings settings;

  /// Shows the start-up splash over the app (main.dart only).
  final bool splash;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Missal',
        navigatorObservers: [
          RouteDepth.instance,
        ], // the Home button's depth (style guide §10)
        debugShowCheckedModeBanner: false,
        theme: themeFor(settings, dark: false),
        darkTheme: themeFor(settings, dark: true),
        // Follow the phone unless Settings says otherwise (R10.2).
        themeMode: switch (settings.theme) {
          ThemeChoice.auto => ThemeMode.system,
          ThemeChoice.light => ThemeMode.light,
          ThemeChoice.dark => ThemeMode.dark,
        },
        // Every screen keeps clear of Android's navigation bar (Jason); see lib/ui/README.md.
        builder: (context, child) {
          final page = ColoredBox(
            color: context.material.pageLo,
            child: SafeArea(top: false, child: child!),
          );
          return splash ? SplashOverlay(child: page) : page;
        },
        home: MainMenuScreen(
          now: now ?? DateTime.now,
          packs: packs ?? openBundledPacks,
          settings: settings,
        ),
      ),
    );
  }
}
