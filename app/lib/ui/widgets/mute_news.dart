// Mute Phone pop-ups: scheduled start and end, and "Mute forced off" with Allow (R8.11, R8.17).
// Shared by the Missal card and Settings, so the forced-off news shows wherever the user is.

import 'package:flutter/material.dart';

import '../../platform/silence.dart';
import '../../state/settings.dart';

/// The pop-up showing now; a new one replaces it, so they never pile up (Jason).
BuildContext? _open;

/// Shows "Mute forced off" once, from whichever screen sees it first (R8.17).
void showForcedNotice(
  BuildContext context,
  Settings settings,
  SilenceService service,
) {
  if (!settings.forcedNotice) return;
  settings.forcedNotice = false;
  showMuteNews(
    context,
    'Mute forced off',
    'Missal needs Do Not Disturb access to mute your phone, so Mute Phone is '
        'Off. Tap Allow and turn on Missal; when you come back, Mute Phone '
        'turns back on. Your times are kept.',
    allow: service.openAccess,
  );
}

/// A pop-up with OK, and Allow when [allow] is given.
void showMuteNews(
  BuildContext context,
  String title,
  String body, {
  Future<bool> Function()? allow,
}) {
  final old = _open;
  if (old != null && old.mounted) Navigator.of(old).pop();
  showDialog<void>(
    context: context,
    builder: (context) {
      _open = context;
      return AlertDialog(
        key: const Key('schedule-news'),
        title: Text(title),
        content: Text(body),
        actions: [
          if (allow != null)
            TextButton(
              key: const Key('schedule-news-allow'),
              onPressed: () {
                Navigator.of(context).pop();
                allow();
              },
              child: const Text('Allow'),
            ),
          FilledButton(
            key: const Key('schedule-news-ok'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    },
  ).whenComplete(() {
    if (_open != null && !_open!.mounted) _open = null;
  });
}
