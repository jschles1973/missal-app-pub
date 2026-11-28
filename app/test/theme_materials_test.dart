// Theme materials on the screens: corners, watermark, the day's color and the season's
// branch (R22.4–R22.9, R22.11, tasks 10.4–10.6).

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/season_motif.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/widgets/surface/background.dart';
import 'package:missal/ui/widgets/surface/ornaments.dart';

import 'support/open_today.dart';

void main() {
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  Future<Settings> open(
    WidgetTester tester,
    DateTime day,
    void Function(Settings) theme,
  ) async {
    final s = Settings.memory();
    theme(s);
    await pumpToday(
      tester,
      MissalApp(now: () => day, packs: packs, settings: s),
    );
    await tester.pumpAndSettle();
    return s;
  }

  ThemeMaterial materialAt(WidgetTester tester, Finder f) =>
      Theme.of(tester.element(f)).extension<ThemeMaterial>()!;

  Finder svg(String name) => find.byWidgetPredicate(
    (w) =>
        w is SvgPicture &&
        (w.bytesLoader as SvgAssetLoader).assetName.endsWith(
          'season/$name.svg',
        ),
  );

  Finder buttonMark(String name) => find.byWidgetPredicate(
    (w) =>
        w is SvgPicture &&
        (w.bytesLoader as SvgAssetLoader).assetName.endsWith(
          'season-buttons/$name.svg',
        ),
  );

  testWidgets(
    'Season: the Advent branch in the corners and the day in violet',
    (tester) async {
      final s = await open(
        tester,
        DateTime(2026, 12, 2),
        (s) => s
          ..theme = ThemeChoice.light
          ..lightStyle = LightStyle.season,
      );
      expect(s.seasonMotif, SeasonMotif.evergreen);
      // Four screen corners, and the top two again in front of the feast card.
      expect(svg('evergreen'), findsNWidgets(6));
      // No crucifix on the Missal screen in any style (Jason, 2026-11-28 evening).
      expect(find.byKey(const Key('crucifix')), findsNothing);
      // Jason's Advent picture on each side of Begin Mass.
      expect(buttonMark('evergreen'), findsNWidgets(2));
      final m = materialAt(tester, find.byKey(const Key('mass-picker')));
      expect(m.activeHi, const Color(0xFF50335E));
      expect(m.mark, ThemeMark.sprig);
    },
  );

  testWidgets('Vespers: card and switch stay red on a green day (Jason)', (
    tester,
  ) async {
    await open(
      tester,
      DateTime(2026, 11, 15),
      (s) => s
        ..theme = ThemeChoice.dark
        ..darkStyle = DarkStyle.vespers
        ..form = 'TLM',
    );
    final m = materialAt(tester, find.byKey(const Key('mass-picker')));
    expect(m.activeHi, const Color(0xFF70242B));
    expect(m.cardLo, const Color(0xFF350B12));
    expect(m.mark, ThemeMark.star);
    // Gold stitching: corners on the card, a running stitch round Begin Mass (Jason, 2026-11-28).
    expect(m.corners, ThemeCorners.vespersStitch);
    expect(m.stitched, isTrue);
  });

  testWidgets('Night Chapel: watermark on Today, none on the Mass screen', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(
      tester,
      DateTime(2026, 11, 29),
      (s) => s
        ..theme = ThemeChoice.dark
        ..darkStyle = DarkStyle.nightChapel,
    );
    expect(find.byKey(const Key('theme-watermark')), findsWidgets);
    // Hidden from TalkBack: nothing in the watermark reaches the semantics tree.
    final wm = find.byKey(const Key('theme-watermark')).first;
    expect(
      find.ancestor(
        of: find.descendant(of: wm, matching: find.byType(Image)).first,
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final mass = find.byWidgetPredicate(
      (w) => w is ThemedBackground && !w.ornaments,
    );
    expect(mass, findsOneWidget);
    for (final key in ['theme-watermark', 'theme-corners']) {
      expect(
        find.descendant(of: mass, matching: find.byKey(Key(key))),
        findsNothing,
      );
    }
    handle.dispose();
  });

  testWidgets('Linen and Parchment: their marks, brackets and ribbon', (
    tester,
  ) async {
    await open(
      tester,
      DateTime(2026, 11, 29),
      (s) => s
        ..theme = ThemeChoice.light
        ..lightStyle = LightStyle.parchment,
    );
    final m = materialAt(tester, find.byKey(const Key('mass-picker')));
    expect(m.mark, ThemeMark.star);
    expect(m.markColor, const Color(0xFFA3271F));
    expect(find.byKey(const Key('feast-ribbon')), findsOneWidget);
    expect(ThemeMaterial.linen.mark, ThemeMark.diamonds);
    expect(ThemeMaterial.linen.corners, ThemeCorners.linenBrackets);
  });

  testWidgets('Season: the top corners show through the Calendar header', (
    tester,
  ) async {
    await open(
      tester,
      DateTime(2027, 1, 29),
      (s) => s
        ..theme = ThemeChoice.light
        ..lightStyle = LightStyle.season,
    );
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    // The weekday letters have their own band, and the start screen's dividers frame the month.
    expect(find.byKey(const Key('weekday-row')), findsOneWidget);
    expect(find.byType(MarkedDivider), findsWidgets);
    final bar = tester.widget<AppBar>(find.byType(AppBar));
    expect(bar.backgroundColor, Colors.transparent);
    // Four behind, and the top two again in front of the calendar.
    expect(find.byType(SvgPicture), findsNWidgets(6));
    // The front pair lines up exactly with the pair behind (Jason saw two sets once).
    final tops = {
      for (final e in find.byType(SvgPicture).evaluate())
        tester.getRect(find.byWidget(e.widget)).top.round(),
    };
    expect(tops.length, 2);
    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('timeline-card')), findsOneWidget);
    // In the timeline the bottom pair is drawn in front too, hugging the card's foot.
    expect(find.byType(SvgPicture), findsNWidgets(8));
    expect(find.byType(Scrollbar), findsWidgets);
  });

  Finder footer(String name) => find.byWidgetPredicate(
    (w) =>
        w is Image &&
        w.key == const Key('theme-footer') &&
        (w.image as AssetImage).assetName.endsWith(name),
  );

  testWidgets('Season and Linen: a picture at the foot of Today and Calendar', (
    tester,
  ) async {
    await open(
      tester,
      DateTime(2026, 12, 2),
      (s) => s
        ..theme = ThemeChoice.light
        ..lightStyle = LightStyle.season,
    );
    expect(footer('season-watermarks/evergreen.webp'), findsOneWidget);
    // The branches sit in the screen's own corners (Jason, 2026-11-28).
    final branch = find.byType(SvgPicture).first;
    final a = tester.getTopLeft(branch), b = tester.getBottomRight(branch);
    expect(a.dy < b.dy ? a.dy : b.dy, seasonTopInset);
    final low = find.byType(SvgPicture).at(2);
    final c = tester.getTopLeft(low), d = tester.getBottomRight(low);
    final screen =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(screen - (c.dy > d.dy ? c.dy : d.dy), seasonBottomInset);
    // The card keeps its place; the top branches drape over it, drawn in front (Jason).
    final card = tester.getRect(find.byKey(const Key('day-card')));
    expect(card.left, 16);
    final front = find.byWidgetPredicate(
      (w) => w is CornerOrnaments && w.overCard,
    );
    expect(
      find.descendant(of: front, matching: find.byType(SvgPicture)),
      findsNWidgets(2),
    );
    await tester.pumpWidget(const SizedBox());
    await open(
      tester,
      DateTime(2026, 12, 2),
      (s) => s
        ..theme = ThemeChoice.light
        ..lightStyle = LightStyle.linen,
    );
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(footer('watermarks/linen-cloth.webp'), findsOneWidget);
    expect(
      ThemeMaterial.vespers.footer!.asset,
      endsWith('vespers-chalice.webp'),
    );
    expect(
      ThemeMaterial.nightChapel.footer!.asset,
      endsWith('night-votives.webp'),
    );
    // The window sits low, a little above the side candles (Jason, 2026-11-28).
    final night = ThemeMaterial.nightChapel.watermark;
    expect(night, hasLength(3));
    expect(night.first.asset, endsWith('night-window.webp'));
    expect(night.first.alignment.y, lessThan(night[1].alignment.y));
    expect(
      ThemeMaterial.parchment('').footer!.asset,
      endsWith('parchment-bible.webp'),
    );
  });
}
