// Rosary opening and closing prayers (Jason 2026-12-16, opening 2026-12-17): the prayers always said, then the
// optional ones, each with a saved switch, laid out like the Settings screen; the rosary prays those switched on. R23.
import 'package:flutter/material.dart';

import '../../domain/rosary/rosary_steps.dart';
import '../../state/rosary_sound.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/home_button.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/surface/raised.dart';
import '../settings/switch_row.dart';

/// One screen for both lists, so opening and closing look and save alike.
class PrayerChoicesScreen extends StatelessWidget {
  const PrayerChoicesScreen._({
    required this.sound,
    required this.title,
    required this.always,
    required this.addHead,
    required this.options,
    required this.notes,
    required this.chosen,
    required this.keyPrefix,
    this.intentions = false,
  });

  factory PrayerChoicesScreen.opening(RosarySound sound) =>
      PrayerChoicesScreen._(
        sound: sound,
        title: 'Opening prayers',
        always: const [
          'Sign of the Cross',
          'Apostles’ Creed',
          'Our Father',
          'Hail Mary ×3',
          'Glory Be',
        ],
        addHead: 'Add after the Sign of the Cross',
        options: optionalOpening,
        notes: const {
          'contrition': 'Sorrow for sin',
          'veni': 'For light and grace',
          'pardon': 'For those who do not believe',
          'morning': 'Offering the day',
        },
        chosen: (s) => s.opening,
        keyPrefix: 'opening',
        intentions: true,
      );

  factory PrayerChoicesScreen.closing(RosarySound sound) =>
      PrayerChoicesScreen._(
        sound: sound,
        title: 'Closing prayers',
        always: const [
          'Hail, Holy Queen',
          'Pray for us, O holy Mother of God',
          'Prayer after the Rosary',
          'Sign of the Cross',
        ],
        addHead: 'Add after them',
        options: optionalClosing,
        notes: const {
          'memorare': 'To Our Lady, for her help',
          'michael': 'For protection',
          'gertrude': 'For the holy souls in Purgatory',
          'requiem': 'For the faithful departed',
        },
        chosen: (s) => s.closing,
        keyPrefix: 'closing',
      );

  final RosarySound sound;
  final String title, addHead, keyPrefix;
  final List<String> always;
  final List<(String, String)> options;
  final Map<String, String> notes;
  final Set<String> Function(RosarySound) chosen;
  final bool intentions; // the opening list also offers the faith, hope and charity intentions aloud

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget head(String s) => Padding(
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
    Widget card(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ThemedPanel(child: Column(children: children)),
    );
    return Scaffold(
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        title: ScreenTitle(title),
      ),
      body: ListenableBuilder(
        listenable: sound,
        builder: (context, _) => ListView(
          children: [
            head('Always prayed'),
            card([
              for (final n in always)
                ListTile(
                  title: Text(n),
                  trailing: Icon(Icons.lock_outline, color: t.muted, size: 20),
                ),
            ]),
            head(addHead),
            card([
              for (final (id, label) in options)
                SettingsSwitchRow(
                  key: Key('$keyPrefix-$id'),
                  // closing headings carry a reason after the comma ("Eternal Rest, for the …"); opening names keep theirs
                  title: intentions ? label : label.split(',').first,
                  subtitle: notes[id] ?? '',
                  value: chosen(sound).contains(id),
                  onChanged: (v) => sound.update(
                    (s) => v ? chosen(s).add(id) : chosen(s).remove(id),
                  ),
                ),
            ]),
            if (intentions) ...[
              head('The three Hail Marys'),
              card([
                SettingsSwitchRow(
                  key: const Key('opening-intentions'),
                  title: 'Say the intentions aloud',
                  subtitle: 'For an increase in faith, hope and charity',
                  value: sound.intentions,
                  onChanged: (v) => sound.update((s) => s.intentions = v),
                ),
              ]),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
