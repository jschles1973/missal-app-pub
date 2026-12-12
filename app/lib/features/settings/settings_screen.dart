import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../platform/app_version.dart';
import '../../platform/feedback.dart';
import '../../platform/pack_files.dart';
import '../../state/settings.dart';
import '../../ui/widgets/style_swatch.dart';
import '../../ui/widgets/text_size_button.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import '../about/about_screen.dart';
import '../silence/silence_settings.dart';
import 'diagram_key.dart';
import 'english_prayer_voice.dart';
import 'latin_prayer_voice.dart';
import 'switch_row.dart';
import '../../ui/widgets/screen_title.dart';

/// Every choice in one place (style guide §8.3).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    this.onCalendar,
    this.onLibrary,
    this.where,
    this.packs,
  });

  /// The open content packs, for About (from the home screen).
  final Packs? packs;

  final Settings settings;

  /// Where the person is (the Mass and its part), added to feedback.
  final String? where;

  /// Open the Calendar or the Library (from the home screen).
  final VoidCallback? onCalendar;
  final VoidCallback? onLibrary;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings;
        final size = s.textSize ?? t.textSize;
        return Scaffold(
          appBar: AppBar(title: const ScreenTitle('Settings')),
          body: ListView(
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              _head(t, 'Appearance'),
              _card(t, [
                _themes(context, t, s),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Text size: ${size.round()} pt',
                          style: TextStyle(fontSize: 15, color: t.ink),
                        ),
                      ),
                      TextSizeButton(
                        icon: Icons.text_decrease,
                        tooltip: 'Decrease font size',
                        onTap: size > t.textSizeMin
                            ? () => s.update(
                                (x) => x.textSize = size - t.textSizeStep,
                              )
                            : null,
                      ),
                      TextSizeButton(
                        icon: Icons.text_increase,
                        tooltip: 'Increase font size',
                        onTap: size < t.textSizeMax
                            ? () => s.update(
                                (x) => x.textSize = size + t.textSizeStep,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Text(
                    'Hail Mary, full of grace, the Lord is with thee.',
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: size,
                      color: t.ink,
                    ),
                  ),
                ),
              ]),
              _head(t, 'Latin Mass: languages'),
              RadioGroup<LatinMode>(
                groupValue: s.latinMode,
                onChanged: (v) => s.update((x) => x.latinMode = v!),
                child: _card(t, [
                  for (final (mode, title, sample) in const [
                    (LatinMode.latin, 'Latin only', 'Dóminus vobíscum.'),
                    (
                      LatinMode.english,
                      'English only',
                      'The Lord be with you.',
                    ),
                    (
                      LatinMode.side,
                      'Side by side',
                      'Dóminus vobíscum. | The Lord be with you.',
                    ),
                    (
                      LatinMode.stack,
                      'Over and under',
                      'Dóminus vobíscum. / The Lord be with you.',
                    ),
                  ])
                    RadioListTile<LatinMode>(
                      key: Key('latin-${mode.name}'),
                      value: mode,
                      title: Text(title),
                      subtitle: Text(
                        sample,
                        style: TextStyle(
                          fontFamily: t.textFont,
                          fontSize: 14,
                          color: t.muted,
                        ),
                      ),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(
                  'The modern Mass is always shown in English.',
                  style: TextStyle(fontSize: 12, color: t.muted),
                ),
              ),
              _head(t, 'Red text'),
              RadioGroup<RubricMode>(
                groupValue: s.rubrics,
                onChanged: (v) => s.update((x) => x.rubrics = v!),
                child: _card(t, [
                  for (final (mode, title, sample) in const [
                    (
                      RubricMode.verbose,
                      'Verbose',
                      'All pray in silence for a moment. A server holds the '
                          'Missal at the chair.',
                    ),
                    (RubricMode.brief, 'Brief', 'Pray in silence.'),
                  ])
                    RadioListTile<RubricMode>(
                      key: Key('rubrics-${mode.name}'),
                      value: mode,
                      title: Text(title),
                      subtitle: Text(
                        sample,
                        style: TextStyle(
                          fontFamily: t.uiFont,
                          fontStyle: FontStyle.italic,
                          fontSize: 13,
                          color: t.rubric,
                        ),
                      ),
                    ),
                ]),
              ),
              _head(t, 'During Mass'),
              _card(t, [
                SettingsSwitchRow(
                  key: const Key('diagram-switch'),
                  title: 'Diagram of the sanctuary',
                  subtitle: 'Who stands where, at the top of the Mass.',
                  value: s.diagram,
                  onChanged: (v) => s.update((x) => x.diagram = v),
                  infoKey: const Key('diagram-key'),
                  infoTip: 'Diagram key',
                  onInfo: () => showInfoDialog(
                    context,
                    title: 'Diagram key',
                    child: DiagramKey(
                      blackLines:
                          s.lightStyle == LightStyle.season &&
                          Theme.of(context).brightness == Brightness.light,
                    ),
                  ),
                ),
                const Divider(height: 1),
                SettingsSwitchRow(
                  key: const Key('reading-line'),
                  title: 'Reading line',
                  subtitle:
                      'A gold line marks where you are. The current line is '
                      'highlighted either way.',
                  value: s.readingLine,
                  onChanged: (v) => s.update((x) => x.readingLine = v),
                ),
                const Divider(height: 1),
                SettingsSwitchRow(
                  key: const Key('glow-switch'),
                  title: 'Glow',
                  subtitle: 'A soft halo around the block you are on.',
                  value: s.glow,
                  onChanged: (v) => s.update((x) => x.glow = v),
                ),
                const Divider(height: 1),
                SettingsSwitchRow(
                  key: const Key('keep-screen-on'),
                  title: 'Keep the screen on',
                  subtitle: 'While a Mass is open.',
                  value: s.keepScreenOn,
                  onChanged: (v) => s.update((x) => x.keepScreenOn = v),
                ),
                const Divider(height: 1),
                SettingsSwitchRow(
                  key: const Key('collapse-silent'),
                  title: 'Collapse silent prayers',
                  subtitle: 'Each run of silent prayers shown as one line.',
                  value: s.collapseSilent,
                  onChanged: (v) => s.update((x) => x.collapseSilent = v),
                ),
              ]),
              _head(t, 'English prayer voice'),
              _card(t, [EnglishPrayerVoice(settings: s)]),
              _head(t, 'Latin prayer voices'),
              _card(t, [LatinPrayerVoice(settings: s)]),
              _head(t, 'Mute Phone'),
              _card(t, [SilenceSettings(settings: s)]),
              _head(t, 'Beta'),
              _card(t, [
                ListTile(
                  key: const Key('send-feedback'),
                  leading: const Icon(Icons.mail_outline),
                  title: const Text('Send feedback'),
                  subtitle: const Text(
                    'Tell us what looked wrong or confusing. The Mass and '
                    'part you were at are added for you.',
                  ),
                  onTap: () => _feedback(context),
                ),
                if (packs case final p?) ...[
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('about'),
                    leading: const Icon(Icons.info_outline),
                    title: const Text('About'),
                    subtitle: const Text('Versions, sources and licenses'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AboutScreen(packs: p),
                      ),
                    ),
                  ),
                ],
              ]),
              if (onCalendar != null || onLibrary != null) ...[
                _head(t, 'Library'),
                _card(t, [
                  if (onCalendar != null)
                    ListTile(
                      title: const Text('Calendar'),
                      subtitle: const Text(
                        'Seasons, feasts, and any day\u2019s Mass',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: onCalendar,
                    ),
                  if (onCalendar != null && onLibrary != null)
                    const Divider(height: 1),
                  if (onLibrary != null)
                    ListTile(
                      title: const Text('Prayers and Parts of the Mass'),
                      subtitle: const Text('Read and learn outside of Mass'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: onLibrary,
                    ),
                ]),
              ],
              const _Version(),
            ],
          ),
        );
      },
    );
  }

  /// Emails [feedbackEmail], or copies the message when there is no email app.
  Future<void> _feedback(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final body = feedbackBody(build: await buildNumber(), where: where);
    const subject = 'Missal feedback';
    if (await sendFeedbackEmail(subject, body)) return;
    await Clipboard.setData(ClipboardData(text: body));
    messenger.showSnackBar(
      const SnackBar(
        key: Key('feedback-copied'),
        content: Text(
          'No email app found. The details are copied: paste them into a '
          'message to $feedbackEmail.',
        ),
      ),
    );
  }

  Widget _head(MissalTokens t, String s) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
    child: Text(
      s.toUpperCase(),
      style: TextStyle(
        fontFamily: t.uiFont,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: t.muted,
      ),
    ),
  );

  Widget _card(MissalTokens t, List<Widget> children) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: ThemedPanel(child: Column(children: children)),
  );

  /// The five themes in one list (Jason, R10.2); see README.md.
  Widget _themes(BuildContext context, MissalTokens t, Settings s) {
    final dark = switch (s.theme) {
      ThemeChoice.dark => true,
      ThemeChoice.light => false,
      ThemeChoice.auto =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    final current = dark ? 'dark-${s.darkStyle.name}' : s.lightStyle.name;
    final choices = [
      (
        'linen',
        'Linen',
        'Light, warm white',
        MissalTokens.light,
        ThemeMaterial.linen,
      ),
      (
        'parchment',
        'Parchment',
        'Light, old paper',
        MissalTokens.parchment,
        ThemeMaterial.parchment(s.seasonColor),
      ),
      (
        'season',
        'Season',
        'Light, in the day\u2019s liturgical color',
        MissalTokens.season(s.seasonColor),
        ThemeMaterial.season(s.seasonColor, s.seasonMotif),
      ),
      (
        'dark-vespers',
        'Vespers',
        'Dark',
        MissalTokens.dark,
        ThemeMaterial.vespers,
      ),
      (
        'dark-nightChapel',
        'Night Chapel',
        'Dark, darkest',
        MissalTokens.nightChapel,
        ThemeMaterial.nightChapel,
      ),
    ];
    return RadioGroup<String>(
      groupValue: current,
      onChanged: (v) => s.update((x) {
        if (v == null) return;
        if (v.startsWith('dark-')) {
          x.theme = ThemeChoice.dark;
          x.darkStyle = DarkStyle.values.byName(v.substring(5));
        } else {
          x.theme = ThemeChoice.light;
          x.lightStyle = LightStyle.values.byName(v);
        }
      }),
      child: Column(
        key: const Key('theme-picker'),
        children: [
          for (final (id, name, note, tk, mat) in choices)
            RadioListTile<String>(
              key: Key('theme-$id'),
              value: id,
              title: Text(name),
              subtitle: Text(note),
              // The same swatch as on the Missal start screen (Jason).
              secondary: StyleSwatch(name: name, t: tk, m: mat, size: 34),
            ),
        ],
      ),
    );
  }
}

/// The app's version at the foot of Settings.
class _Version extends StatelessWidget {
  const _Version();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FutureBuilder<String>(
      future: appBuildLine(),
      builder: (context, snap) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        child: Text(
          'Missal \u00b7 ${snap.data ?? ''}',
          key: const Key('app-version'),
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: t.uiFont, fontSize: 13, color: t.muted),
        ),
      ),
    );
  }
}
