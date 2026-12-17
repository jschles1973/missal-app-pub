// Rosary closing prayers (Jason 2026-12-16): the three always prayed, then the optional ones, each with a switch,
// laid out like the Settings screen; the rosary prays the ones switched on, in this order. R23.
import 'package:flutter/material.dart';

import '../../ui/widgets/home_button.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../state/rosary_sound.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/surface/raised.dart';
import '../settings/switch_row.dart';

class ClosingPrayersScreen extends StatelessWidget {
  const ClosingPrayersScreen({super.key, required this.sound});
  final RosarySound sound;

  static const always = [
    'Hail, Holy Queen',
    'Pray for us, O holy Mother of God',
    'Prayer after the Rosary',
  ];
  static const _notes = {
    'memorare': 'To Our Lady, for her help',
    'michael': 'For protection',
    'gertrude': 'For the holy souls in Purgatory',
    'requiem': 'For the faithful departed',
  };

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
        title: const ScreenTitle('Closing prayers'),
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
            head('Add after them'),
            card([
              for (final (id, label) in optionalClosing)
                SettingsSwitchRow(
                  key: Key('closing-$id'),
                  title: label.split(',').first,
                  subtitle: _notes[id] ?? '',
                  value: sound.closing.contains(id),
                  onChanged: (v) => sound.update(
                    (s) => v ? s.closing.add(id) : s.closing.remove(id),
                  ),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}
