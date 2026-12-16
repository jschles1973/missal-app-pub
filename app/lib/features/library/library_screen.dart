import 'package:flutter/material.dart';

import '../../domain/model.dart';
import '../../domain/parts_of_mass.dart';
import '../../state/settings.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/settings_button.dart';
import '../../ui/widgets/screen_title.dart';
import '../rosary/rosary_screen.dart';

/// The Library (R7): shelves for reading outside of Mass.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.prayers,
    required this.settings,
  });

  final List<Prayer> prayers;
  final Settings settings;

  static const _later = [
    ('Hymnal', 'Version 2'),
    ('Saints and feast days', 'Version 2'),
    ('Catechism', 'Later'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    void open(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(
        title: const ScreenTitle('Library'),
        actions: [SettingsIconButton(settings: settings)],
      ),
      body: ListView(
        children: [
          _shelf(
            t,
            key: const Key('shelf-parts'),
            icon: Icons.church_outlined,
            title: 'Parts of the Mass',
            sub: 'What each part means, and what you do',
            onTap: () => open(_PartsScreen(settings: settings)),
          ),
          _shelf(
            t,
            key: const Key('shelf-prayers'),
            icon: Icons.menu_book_outlined,
            title: 'Prayers',
            sub: 'English, Latin, or both',
            onTap: () =>
                open(_PrayersScreen(prayers: prayers, settings: settings)),
          ),
          _shelf(
            t,
            key: const Key('shelf-rosary'),
            icon: Icons.blur_circular_outlined,
            title: 'Rosary',
            sub: 'Pray the rosary, bead by bead',
            onTap: () =>
                open(RosaryScreen(prayers: prayers, settings: settings)),
          ),
          for (final (title, sub) in _later)
            _shelf(
              t,
              icon: Icons.lock_clock_outlined,
              title: title,
              sub: sub,
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('This shelf comes in a later version.'),
                ),
              ),
              muted: true,
            ),
        ],
      ),
    );
  }

  Widget _shelf(
    MissalTokens t, {
    Key? key,
    required IconData icon,
    required String title,
    required String sub,
    required VoidCallback onTap,
    bool muted = false,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
    // Each shelf on a panel in the theme's material (Jason).
    child: ThemedPanel(
      child: ListTile(
        key: key,
        leading: Icon(icon, size: 30, color: muted ? t.muted : t.rubric),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: muted ? t.muted : t.ink,
          ),
        ),
        subtitle: Text(
          sub,
          style: TextStyle(
            fontFamily: t.textFont,
            fontSize: 14,
            color: t.muted,
          ),
        ),
        onTap: onTap,
      ),
    ),
  );
}

/// A searchable list grouped under headings.
class _GroupedList<T> extends StatefulWidget {
  const _GroupedList({
    required this.title,
    required this.hint,
    required this.items,
    required this.group,
    required this.text,
    required this.tile,
    required this.settings,
  });

  final String title;
  final String hint;
  final Settings settings;
  final List<T> items;
  final String Function(T) group;
  final String Function(T) text;
  final Widget Function(BuildContext, T) tile;

  @override
  State<_GroupedList<T>> createState() => _GroupedListState<T>();
}

class _GroupedListState<T> extends State<_GroupedList<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final q = _q.toLowerCase();
    final m = context.material;
    final groups = <(String, List<Widget>)>[];
    for (final e in widget.items) {
      if (q.isNotEmpty && !widget.text(e).toLowerCase().contains(q)) continue;
      if (groups.isEmpty || groups.last.$1 != widget.group(e)) {
        groups.add((widget.group(e), []));
      }
      groups.last.$2.add(widget.tile(context, e));
    }
    // Each group on the shelves' textured panel, rows parted by thin lines (Jason).
    final rows = <Widget>[
      for (final (name, tiles) in groups) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(
            name.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: t.muted,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ThemedPanel(
            child: Column(
              children: [
                for (final (i, tile) in tiles.indexed) ...[
                  if (i > 0)
                    Divider(height: 1, color: m.edge.withValues(alpha: .35)),
                  tile,
                ],
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: 16),
    ];
    return Scaffold(
      appBar: AppBar(
        title: ScreenTitle(widget.title),
        actions: [SettingsIconButton(settings: widget.settings)],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              key: const Key('library-search'),
              decoration: InputDecoration(
                hintText: widget.hint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          ...rows,
        ],
      ),
    );
  }
}

class _PrayersScreen extends StatelessWidget {
  const _PrayersScreen({required this.prayers, required this.settings});

  final List<Prayer> prayers;
  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _GroupedList<Prayer>(
      title: 'Prayers',
      settings: settings,
      hint: 'Search, e.g. Memorare or Salve',
      items: prayers,
      group: (p) => p.group,
      text: (p) => '${p.en} ${p.la ?? ''}',
      tile: (context, p) => ListTile(
        title: Text(p.en, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          p.la ?? 'English only',
          style: TextStyle(fontFamily: t.textFont, color: t.muted),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _PrayerScreen(prayer: p, settings: settings),
          ),
        ),
      ),
    );
  }
}

class _PrayerScreen extends StatelessWidget {
  const _PrayerScreen({required this.prayer, required this.settings});

  final Prayer prayer;
  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final p = prayer;
    final hasLatin = p.lines.any((l) => l.la.isNotEmpty);
    final mode = hasLatin ? settings.latinMode : LatinMode.english;
    final size = settings.textSize ?? t.textSize;
    TextStyle style({bool english = false}) => TextStyle(
      fontFamily: t.textFont,
      fontSize: english && mode != LatinMode.english ? size * 0.92 : size,
      height: 1.45,
      fontStyle: english && mode != LatinMode.english
          ? FontStyle.italic
          : FontStyle.normal,
      color: t.ink,
    );
    Widget who(Line l) => l.who.isEmpty
        ? const SizedBox()
        : Padding(
            padding: const EdgeInsets.only(right: 6, top: 4),
            child: Text(
              l.who,
              style: TextStyle(
                fontSize: size * 0.8,
                fontWeight: FontWeight.w700,
                color: t.rubric,
              ),
            ),
          );
    Widget line(Line l) {
      final la = Text(l.la, style: style());
      final en = Text(l.en, style: style(english: true));
      final Widget body = switch (mode) {
        _ when l.la.isEmpty => Text(l.en, style: style()),
        LatinMode.latin => la,
        LatinMode.english => Text(l.en, style: style()),
        LatinMode.side => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: la),
            const SizedBox(width: 10),
            Expanded(child: en),
          ],
        ),
        LatinMode.stack => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [la, const SizedBox(height: 2), en],
        ),
      };
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            who(l),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: ScreenTitle(p.en)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Text(
            p.en,
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 28,
              height: 1.1,
              color: t.ink,
            ),
          ),
          if (p.la != null)
            Text(
              p.la!,
              style: TextStyle(
                fontFamily: t.textFont,
                fontSize: 18,
                fontStyle: FontStyle.italic,
                color: t.muted,
              ),
            ),
          const SizedBox(height: 16),
          for (final l in p.lines) line(l),
          if (p.note != null) ...[
            const SizedBox(height: 8),
            Text(
              p.note!,
              style: TextStyle(fontSize: 13, color: t.muted, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _PartsScreen extends StatelessWidget {
  const _PartsScreen({required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _GroupedList<MassPart>(
      title: 'Parts of the Mass',
      settings: settings,
      hint: 'Search, e.g. Kyrie',
      items: massParts,
      group: (e) => e.group,
      text: (e) => '${e.en} ${e.la ?? ''}',
      tile: (context, e) => ListTile(
        title: Text(
          e.en,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: e.what == null ? t.muted : t.ink,
          ),
        ),
        subtitle: Text(
          e.la ?? 'Entry not written yet',
          style: TextStyle(fontFamily: t.textFont, color: t.muted),
        ),
        onTap: e.what == null
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('This entry is not written yet.')),
              )
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => _PartScreen(part: e)),
              ),
      ),
    );
  }
}

class _PartScreen extends StatelessWidget {
  const _PartScreen({required this.part});

  final MassPart part;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final e = part;
    Widget head(String s) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Text(
        s.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: t.muted,
        ),
      ),
    );
    Widget para(String s) => Text(
      s,
      style: TextStyle(
        fontFamily: t.textFont,
        fontSize: 18,
        height: 1.45,
        color: t.ink,
      ),
    );
    Widget form(String title, String? text) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: t.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: t.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              text ?? '',
              style: TextStyle(fontSize: 14, height: 1.35, color: t.ink),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: ScreenTitle(e.en)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            e.en,
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 28,
              height: 1.1,
              color: t.ink,
            ),
          ),
          if (e.la != null)
            Text(
              e.la!,
              style: TextStyle(
                fontFamily: t.textFont,
                fontSize: 18,
                fontStyle: FontStyle.italic,
                color: t.muted,
              ),
            ),
          head('What it is'),
          para(e.what!),
          head('What you do'),
          para(e.you ?? ''),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                form('Modern Mass', e.modern),
                const SizedBox(width: 8),
                form('Latin Mass (1962)', e.latin),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
