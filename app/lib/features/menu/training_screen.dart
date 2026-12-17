// The Training screen: learning tools, each "coming soon" until it is built.
// Requirements R21.4 and R21.5, design §6.2, task 9.8.4; the items are in specs/backlog.md.

import 'package:flutter/material.dart';

import '../../ui/widgets/home_button.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/settings_button.dart';
import '../../ui/widgets/screen_title.dart';

/// Lists the training tools in the Library's look: an icon, then a title and description.
class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key, required this.settings});

  final Settings settings;

  static const items = [
    (
      Icons.volume_up_outlined,
      'Hear the Mass spoken',
      'The whole Latin Mass read aloud',
    ),
    (
      Icons.forum_outlined,
      'Responses',
      'Answer the priest as Server or People',
    ),
    (
      Icons.record_voice_over_outlined,
      'Latin primer',
      'How Church Latin sounds, letter by letter',
    ),
    (Icons.quiz_outlined, 'Quizzes', 'What happens next? What do you do now?'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(
        leading: const NavLeading(),
        leadingWidth: NavLeading.width,
        title: const ScreenTitle('Training'),
        actions: [SettingsIconButton(settings: settings)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          for (final (icon, title, sub) in items)
            // Each lesson on a panel in the theme's material (Jason).
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ThemedPanel(
                child: ListTile(
                  key: Key('training-$title'),
                  enabled: false,
                  leading: Icon(icon, size: 30, color: t.muted),
                  title: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: t.muted,
                    ),
                  ),
                  subtitle: Text(
                    '$sub · coming soon',
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: 14,
                      color: t.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
