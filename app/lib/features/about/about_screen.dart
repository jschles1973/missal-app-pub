import 'package:flutter/material.dart';

import '../../ui/widgets/home_button.dart';
import '../../data/content_pack.dart';
import '../../platform/app_version.dart';
import '../../platform/pack_files.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/screen_title.dart';

/// About (task 9.1, R9.4, R11.1): versions, and every text's source and license.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.packs, this.buildNo});

  final Packs packs;

  /// About's two build lines (R16.3); null reads them from the app.
  final Future<List<String>>? buildNo;

  static const _packNames = {
    'core': 'Latin Mass, calendar and prayers',
    'of-ordinary-en': 'Modern Mass texts (English)',
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final list = [packs.core, packs.ordinary];
    // Listed once, and restricted if either pack says so.
    final sources =
        <String, ({String name, String license, bool restricted})>{};
    for (final p in list) {
      for (final s in p.sources) {
        final had = sources[s.id];
        sources[s.id] = (
          name: s.name,
          license: s.license,
          restricted: s.restricted || (had?.restricted ?? false),
        );
      }
    }
    final ordered = sources.entries.toList()
      ..sort((a, b) => a.value.name.compareTo(b.value.name));
    return Scaffold(
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        title: const ScreenTitle('About'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Text(
            'Missal',
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 26,
              color: t.ink,
            ),
          ),
          Text(
            'Beta',
            key: const Key('about-beta'),
            style: TextStyle(color: t.muted),
          ),
          // Our build number, then Android's version code, under Beta and above Content (Jason).
          FutureBuilder<List<String>>(
            future: buildNo ?? appBuildLines(),
            builder: (context, snap) => Column(
              key: const Key('about-build'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in snap.data ?? const <String>[])
                  Text(line, style: TextStyle(color: t.muted)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _head(t, 'Content'),
          for (final p in list) _pack(t, p),
          const SizedBox(height: 16),
          _head(t, 'Sources and licenses'),
          for (final e in ordered)
            Padding(
              key: Key('source-${e.key}'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.value.name, style: TextStyle(color: t.ink)),
                  Text(
                    e.value.license,
                    style: TextStyle(
                      fontSize: 13,
                      color: e.value.restricted ? t.rubric : t.muted,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Texts marked in red are under copyright and are in this beta '
            'for testing only.',
            style: TextStyle(fontSize: 13, color: t.muted),
          ),
        ],
      ),
    );
  }

  Widget _pack(MissalTokens t, ContentPack p) {
    final info = p.info;
    final id = info['id'] ?? '?';
    return ListTile(
      key: Key('pack-$id'),
      contentPadding: EdgeInsets.zero,
      title: Text(_packNames[id] ?? id),
      subtitle: Text('Version ${info['version'] ?? '?'}'),
    );
  }

  Widget _head(MissalTokens t, String s) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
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
}
