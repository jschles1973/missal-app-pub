// The settings gear that opens Settings, reused on every screen's top-right corner.
import 'package:flutter/material.dart';

import '../../features/settings/settings_screen.dart';
import '../../platform/pack_files.dart';
import '../../state/settings.dart';

/// A gear icon in the title row or AppBar actions that opens Settings (R21.11).
class SettingsIconButton extends StatelessWidget {
  const SettingsIconButton({
    super.key,
    required this.settings,
    this.packs,
    this.where,
    this.onCalendar,
    this.onLibrary,
    this.onBeforeOpen,
    this.onAfterClose,
  });

  final Settings settings;

  /// The open content packs, for About (from the home screen).
  final Packs? packs;

  /// Where the person is (the Mass and its part), added to feedback.
  final String? where;

  /// Open the Calendar or the Library (from the home screen).
  final VoidCallback? onCalendar;
  final VoidCallback? onLibrary;

  /// Optional hooks run before opening Settings and after returning from it.
  final VoidCallback? onBeforeOpen;
  final VoidCallback? onAfterClose;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('open-settings'),
      tooltip: 'Settings',
      icon: const Icon(Icons.settings_outlined),
      onPressed: () {
        onBeforeOpen?.call();
        // From the home screen, Calendar and Library leave Settings first (R21.11).
        VoidCallback? popThen(VoidCallback? open) => open == null
            ? null
            : () {
                Navigator.of(context).pop();
                open();
              };
        Navigator.of(context)
            .push(
              MaterialPageRoute<void>(
                builder: (context) => SettingsScreen(
                  settings: settings,
                  packs: packs,
                  where: where,
                  onCalendar: popThen(onCalendar),
                  onLibrary: popThen(onLibrary),
                ),
              ),
            )
            .then((_) => onAfterClose?.call());
      },
    );
  }
}
