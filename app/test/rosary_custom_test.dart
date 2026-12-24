// Rosary Customization (R23.20-R23.22, Jason 2026-12-21, Build 32/33/34): pure-Dart overrides, locked patterns,
// persistence, full asset variants, pencil-on-box icon, scrollbar, 4x part loupe, and popup live refresh.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/rosary_custom.dart';
import 'package:missal/features/rosary/rosary_custom_screen.dart';
import 'package:missal/features/rosary/rosary_custom_tiles.dart';
import 'package:missal/features/rosary/rosary_picker_window.dart';
import 'package:missal/features/rosary/rosary_picture.dart';
import 'package:missal/features/rosary/rosary_thumb.dart';
import 'package:missal/state/rosary_custom_store.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _readSheet(String id) =>
    jsonDecode(File('assets/rosary/$id/sheet.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('pilot rosaries carry full option catalogs and apply overrides cleanly', () {
    // #15 St. Michael: 2 chains, 2 crucifixes, 2 centerpieces, 5 aves
    final raw15 = _readSheet('15');
    final opt15 = RosaryOptions.fromSheet(raw15);
    expect(opt15.chains, ['paracord_camo', 'paracord_black_red']);
    expect(opt15.crucifixes.length, 2);
    expect(opt15.aves.length, 5);
    final mod15 = const RosaryCustom(
      crucifix: 'crucifix_alt_st_benedict',
      chain: 'paracord_black_red',
      aveMode: 'multi',
      variation: 'strong',
    ).applyToSheetJson(raw15);
    expect((mod15['cfg']['parts'] as Map)['CX'], 'crucifix_alt_st_benedict');
    expect((mod15['cfg']['parts'] as Map)['CC'], 'paracord_black_red');
    expect(mod15['chain_tile_name'], 'chain_tile_paracord_black_red');
    expect(mod15['cfg']['ave_pattern'], 'multi');
    expect(mod15['cfg']['ave_variation'], 'strong');

    // #21 Garden of Mary: 3 crucifixes, 3 centerpieces, 4 paters, Sequence mode
    final raw21 = _readSheet('21');
    final opt21 = RosaryOptions.fromSheet(raw21);
    expect(opt21.crucifixes.length, 3);
    expect(opt21.centerpieces.length, 3);
    expect(opt21.paters.length, 4);
    final mod21 = const RosaryCustom(
      crucifix: 'crucifix_alt_rose_trellis',
      paterMode: 'series',
    ).applyToSheetJson(raw21);
    expect(mod21['cfg']['pater_pattern'], 'series');
    expect((mod21['cfg']['pater_palette'] as List).length, 4);
    expect(
      mod21['fg_eyes']['CX'],
      raw21['part_eyes']['crucifix_alt_rose_trellis']['CX'],
    );

    // #26 World Mission: locked Ave & Pater patterns stay locked while Variability and Pearl/Gem still apply
    final raw26 = _readSheet('26');
    final opt26 = RosaryOptions.fromSheet(raw26);
    expect(opt26.aveLocked, isTrue);
    expect(opt26.paterLocked, isTrue);
    expect(opt26.hasGemPalette, isTrue);
    expect(opt26.centerpieces.length, 8);
    final mod26 = const RosaryCustom(
      aveMode: 'mono',
      aveFinish: 'gem',
      paterMode: 'mono',
      variation: 'strong',
    ).applyToSheetJson(raw26);
    expect(mod26['cfg']['ave_pattern'], 'by_decade');
    expect(mod26['cfg']['pater_pattern'], 'fixed');
    expect(mod26['cfg']['ave_variation'], 'strong');
    expect((mod26['cfg']['ave_palette'] as List).first, 'ave_gem_green');
    expect((mod26['cfg']['intro_sequence_aves'] as List).first, 'ave_gem_red');
    // #30 WWII Combat: both chain options exported
    final opt30 = RosaryOptions.fromSheet(_readSheet('30'));
    expect(opt30.chains, ['chain_oval_link', 'chain_ball']);
  });

  test('partDisplayName formats readable names', () {
    expect(
      partDisplayName('ave_option_atlantic_sea_glass'),
      'Atlantic Sea Glass',
    );
    expect(partDisplayName('crucifix_alt_rose_trellis'), 'Rose Trellis');
    expect(partDisplayName('crucifix_default'), 'Default');
    expect(partDisplayName('crucifix_alt'), 'Alternate');
  });

  testWidgets(
    'Customization screen saves #15 overrides, supports #21 Sequence and #18, and opens from picker',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(824, 1830);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final store = RosaryCustomStore();
      await store.load();

      // Open #15 St. Michael directly: pick alternate crucifix, alternate chain, Multi-color, Full variability
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: RosaryCustomScreen(preset: '15', store: store),
        ),
      );
      await t.pumpAndSettle();
      // Build 34/35 (R23.22/23): fixed title, right scrollbar, preview full-screen button, and 4x press-and-hold loupe
      expect(find.text('Customize Rosary'), findsOneWidget);
      expect(find.byKey(const Key('custom-scrollbar')), findsOneWidget);
      expect(
        find.byKey(const Key('custom-preview-full-screen')),
        findsOneWidget,
      );
      final holdCx = await t.startGesture(
        t.getCenter(
          find.byKey(const Key('custom-cx-crucifix_alt_st_benedict')),
        ),
      );
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('custom-part-loupe')), findsOneWidget);
      expect(
        find.byKey(const Key('custom-part-loupe-img-crucifix_alt_st_benedict')),
        findsOneWidget,
      );
      await holdCx.up();
      await t.pump();
      expect(find.byKey(const Key('custom-part-loupe')), findsNothing);
      expect(find.text('CHAIN / CORD'), findsOneWidget);
      expect(find.byKey(const Key('custom-accessories-tbd')), findsOneWidget);
      // Live preview displays all 5 decades with 1 Pater + all 10 Ave beads (11 images per decade row)
      for (var d = 1; d <= 5; d++) {
        expect(
          find.descendant(
            of: find.byKey(Key('preview-decade-$d')),
            matching: find.byType(Image),
          ),
          findsNWidgets(11),
        );
      }
      expect(find.byKey(const Key('custom-row-cx')), findsOneWidget);
      expect(find.byKey(const Key('custom-row-cp')), findsOneWidget);
      await t.tap(find.byKey(const Key('custom-cx-crucifix_alt_st_benedict')));
      await t.pump();
      await t.ensureVisible(
        find.byKey(const Key('custom-cc-paracord_black_red')),
      );
      await t.tap(find.byKey(const Key('custom-cc-paracord_black_red')));
      await t.pump();
      await t.ensureVisible(find.text('Multi-color'));
      await t.tap(find.text('Multi-color'));
      await t.pump();
      await t.ensureVisible(find.text('Full'));
      await t.tap(find.text('Full'));
      await t.pump();
      await t.tap(find.byKey(const Key('custom-apply')));
      await t.pumpAndSettle();
      final saved15 = store.forRosary('15');
      expect(saved15.crucifix, 'crucifix_alt_st_benedict');
      expect(saved15.chain, 'paracord_black_red');
      expect(saved15.aveMode, 'multi');
      expect(saved15.variation, 'strong');

      // Open #18 (non-pilot rosary) cleanly: shows Variability and Accessories TBD
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: RosaryCustomScreen(preset: '18', store: store),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('custom-variability')), findsOneWidget);
      expect(find.byKey(const Key('custom-accessories-tbd')), findsOneWidget);
      expect(find.text('CHAIN / CORD'), findsNothing);

      // Picker window exposes the pencil-on-box Customize icon button (R23.22)
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: Scaffold(
            body: RosaryPickerWindow(
              preset: '21',
              onPreset: (_) {},
              dark: true,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('customize-rosary')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('customize-rosary')),
          matching: find.byIcon(Icons.edit_square),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('customize-rosary')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('custom-pater-mode')), findsOneWidget);

      // Carousel shows left/right side-scroll controls when a row has >3 options
      await t.pumpWidget(
        MaterialApp(
          key: const ValueKey('carousel-test'),
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: Scaffold(
            body: CustomPartCarousel(
              preset: '21',
              title: 'CRUCIFIX',
              items: const [
                'crucifix_default',
                'crucifix_alt_rose_trellis',
                'crucifix_alt_lily_vine',
                'paternoster_scarlet_rose',
              ],
              active: 'crucifix_default',
              onPick: (_) {},
              keyPrefix: 'cx',
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.byKey(const Key('custom-scroll-left-cx')), findsOneWidget);
      expect(find.byKey(const Key('custom-scroll-right-cx')), findsOneWidget);

      // Saving a customization updates RosaryThumb live via RosaryPicture (same pipeline as viewer); Reset reverts it
      await RosaryCustomStore.instance.load();
      await RosaryCustomStore.instance.reset('15');
      await t.pumpWidget(
        MaterialApp(
          key: const ValueKey('thumb-live-test'),
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: const Scaffold(body: RosaryThumb(preset: '15', dark: true)),
        ),
      );
      await t.pump();
      expect(find.byKey(const Key('rosary-thumb-custom-15')), findsNothing);
      await t.runAsync(() async {
        await RosaryCustomStore.instance.save(
          '15',
          const RosaryCustom(
            crucifix: 'crucifix_alt_st_benedict',
            chain: 'paracord_black_red',
          ),
        );
      });
      for (
        var i = 0;
        i < 30 &&
            find.byKey(const Key('rosary-thumb-custom-15')).evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump();
      }
      expect(find.byKey(const Key('rosary-thumb-custom-15')), findsOneWidget);
      expect(find.byType(RosaryPicture), findsOneWidget);
      await t.runAsync(() => RosaryCustomStore.instance.reset('15'));
      await t.pump();
      expect(find.byKey(const Key('rosary-thumb-custom-15')), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    },
  );
}
