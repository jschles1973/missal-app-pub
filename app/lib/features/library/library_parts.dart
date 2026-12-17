// The Library's Parts of the Mass shelf: the list of parts and each part's page (R7).
part of 'library_screen.dart';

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
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        title: ScreenTitle(e.en),
      ),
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
