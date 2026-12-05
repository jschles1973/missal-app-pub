// A Settings switch row whose words wrap at the middle, with room for an (i)
// button, and the standard centered info pop-up (R2.8).

import 'package:flutter/material.dart';

import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';

/// Words on the left half, an optional (i) button centered on the switch line, then the switch.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.infoKey,
    this.infoTip,
    this.onInfo,
  });

  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key? infoKey;
  final String? infoTip;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Row(
          children: [
            SizedBox(
              width: box.maxWidth / 2 - 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.bodyLarge),
                  Text(subtitle, style: text.bodyMedium),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(width: 56, child: onInfo == null ? null : _info(context)),
            const SizedBox(width: 12),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }

  Widget _info(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: 48,
      child: ControlFace(
        radius: 999,
        child: Material(
          type: MaterialType.transparency,
          child: IconButton(
            key: infoKey,
            tooltip: infoTip,
            icon: Icon(Icons.info_outline, color: context.material.controlInk),
            onPressed: onInfo,
          ),
        ),
      ),
    ),
  );
}

/// The standard Settings info pop-up: centered, on the feast-card surface, title and close (Jason).
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  required Widget child,
}) => showDialog<void>(
  context: context,
  builder: (context) {
    final t = context.tokens;
    final ink = context.material.cardInk;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: RaisedSurface(
        padding: const EdgeInsets.fromLTRB(18, 8, 8, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontFamily: t.textFont,
                        fontSize: 22,
                        color: ink,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('info-close'),
                    tooltip: 'Close',
                    icon: Icon(Icons.close, color: ink),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Flexible(child: SingleChildScrollView(child: child)),
            ],
          ),
        ),
      ),
    );
  },
);
