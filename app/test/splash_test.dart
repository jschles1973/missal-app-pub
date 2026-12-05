// The start-up splash, and the version shown on it and in Settings.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/platform/app_version.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/features/settings/settings_screen.dart';
import 'package:missal/ui/splash/splash.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:package_info_plus/package_info_plus.dart';

// Our build number, from the repo's BUILD_NUMBER file via make packs.
final _line =
    'Build ${File('../BUILD_NUMBER').readAsStringSync().trim()}, Android version code 98';

Widget _host(Widget child) => MaterialApp(home: child);

// The version arrives from the platform asynchronously.
Future<void> _settleVersion(WidgetTester tester) async {
  await tester.runAsync(appBuildLine);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    debugOnAndroid = true;
    PackageInfo.setMockInitialValues(
      appName: 'Missal',
      packageName: 'org.missalapp.missal',
      version: '1.0.0',
      buildNumber: '98',
      buildSignature: '',
    );
  });

  test(
    'the line reads our build number and the version code (R16.3)',
    () async {
      expect(await appBuildLine(), _line);
    },
  );

  testWidgets('the splash shows MISSAL and the version', (tester) async {
    await tester.pumpWidget(_host(const Splash(at: Duration(seconds: 1))));
    await _settleVersion(tester);
    expect(find.text('MISSAL'), findsOneWidget);
    expect(find.text(_line), findsOneWidget);
  });

  testWidgets('the splash fades into the app on its own', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SplashOverlay(child: const Text('home'))),
    );
    expect(find.byKey(const Key('splash')), findsOneWidget);
    await tester.pump(splashHold);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a tap skips the splash', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SplashOverlay(child: const Text('home'))),
    );
    await tester.tap(find.byKey(const Key('splash')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byKey(const Key('splash')), findsNothing);
    await tester.pump(splashHold);
  });

  testWidgets('Settings ends with the version', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('missal/silence'),
          (c) async => c.method == 'status' ? <String, Object>{} : true,
        );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.light, ThemeMaterial.linen),
        home: SettingsScreen(settings: Settings.memory()),
      ),
    );
    await _settleVersion(tester);
    final version = find.byKey(const Key('app-version'));
    await tester.scrollUntilVisible(
      version,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _settleVersion(tester);
    expect(find.text('Missal · $_line'), findsOneWidget);
  });

  testWidgets('splash text has no underline over the app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => SplashOverlay(child: child!),
        home: const Text('home'),
      ),
    );
    await tester.runAsync(appBuildLine);
    await tester.pump();
    await tester.pump();
    for (final t in [
      'MISSAL',
      'Two Forms. One Mass. One App.',
      'QUINIDORE LABS',
      _line,
    ]) {
      final rich = tester.widget<RichText>(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText() == t,
        ),
      );
      expect(rich.text.style?.decoration, TextDecoration.none, reason: t);
    }
    await tester.pump(splashHold);
    await tester.pumpAndSettle();
  });

  testWidgets('the splash shows the tagline and the maker\'s line', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const Splash(at: Duration(seconds: 2))));
    expect(find.text('Two Forms. One Mass. One App.'), findsOneWidget);
    expect(find.text('FROM'), findsOneWidget);
    expect(find.text('QUINIDORE LABS'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('the maker\'s line fades in after the chalice', (tester) async {
    await tester.pumpWidget(_host(const Splash(at: Duration.zero)));
    expect(_makerOpacity(tester), 0);
    await tester.pumpWidget(
      _host(const Splash(at: Duration(milliseconds: 1600))),
    );
    expect(_makerOpacity(tester), 1);
  });

  testWidgets('with animations off the maker\'s line shows at once', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Splash(at: Duration.zero),
        ),
      ),
    );
    expect(_makerOpacity(tester), 1);
  });

  testWidgets('a screen reader hears one sentence for the splash', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const Splash(at: Duration(seconds: 2))));
    expect(
      find.bySemanticsLabel(
        'Missal. Two Forms. One Mass. One App. From Quinidore Labs.',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}

double _makerOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(
        of: find.byKey(const Key('splash-maker')),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;
