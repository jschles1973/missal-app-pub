// The large Choose Rosary window (Jason 2026-12-18), opened by the expand button on the launch screen: a near-square
// framed card, a drop-down of names at the top, the whole rosary with large ‹ › and swipes, its name below. R23.
import 'package:flutter/material.dart';

import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import 'customize_icon.dart';
import 'rosary_custom_screen.dart';
import 'rosary_thumb.dart';
import 'rosary_viewer_screen.dart';
import 'rosary_views.dart';

class RosaryPickerWindow extends StatefulWidget {
  const RosaryPickerWindow({
    super.key,
    required this.preset,
    required this.onPreset,
    required this.dark,
  });
  final String preset;
  final ValueChanged<String> onPreset;
  final bool dark;

  static Future<void> show(
    BuildContext context, {
    required String preset,
    required ValueChanged<String> onPreset,
    required bool dark,
  }) => showDialog<void>(
    context: context,
    builder: (_) =>
        RosaryPickerWindow(preset: preset, onPreset: onPreset, dark: dark),
  );

  @override
  State<RosaryPickerWindow> createState() => _RosaryPickerWindowState();
}

class _RosaryPickerWindowState extends State<RosaryPickerWindow> {
  late String preset = widget.preset;

  void _pick(String id) {
    setState(() => preset = id);
    widget.onPreset(id); // the same setting as the launch screen's
  }

  void _step(int d) {
    final ids = rosaryPresets.keys.toList(), i = ids.indexOf(preset);
    _pick(ids[(i + d + ids.length) % ids.length]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    final side =
        MediaQuery.sizeOf(context).width -
        20; // the phone's width less a little each side (Jason)
    final ink = TextStyle(
      fontFamily: t.textFont,
      fontSize: 18,
      color: m.cardInk,
    );
    Widget arrow(String key, String tip, IconData icon, int d) => IconButton(
      key: Key(key),
      tooltip: tip,
      icon: Icon(icon, size: 56),
      color: m.cardInk,
      onPressed: () => _step(d),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: SizedBox.square(
        dimension: side,
        child: Stack(
          children: [
            RaisedSurface(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButton<String>(
                          key: const Key('picker-preset'),
                          isExpanded: true,
                          value: preset,
                          style: ink,
                          items: [
                            for (final e in rosaryPresets.entries)
                              DropdownMenuItem(
                                value: e.key,
                                child: Text('${e.value} (${e.key})'),
                              ),
                          ],
                          onChanged: (id) => id == null ? null : _pick(id),
                        ),
                      ),
                      RosaryCustomizeButton(
                        color: m.cardInk,
                        size: 22,
                        onPressed: () =>
                            RosaryCustomScreen.open(context, preset),
                      ),
                      IconButton(
                        key: const Key('picker-full-screen'),
                        tooltip: 'Full screen',
                        icon: const Icon(Icons.fullscreen),
                        color: m.cardInk,
                        onPressed: () => RosaryViewerScreen.open(
                          context,
                          preset,
                          onPreset: _pick,
                        ),
                      ),
                      IconButton(
                        key: const Key('picker-close'),
                        tooltip: 'Close',
                        icon: const Icon(Icons.close),
                        color: m.cardInk,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, box) => Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width:
                                box.maxHeight *
                                905 /
                                1408, // the picture's own shape
                            height: box.maxHeight,
                            child: RosaryThumb(
                              key: ValueKey(preset),
                              preset: preset,
                              dark: widget.dark,
                              width: box.maxHeight * 905 / 1408,
                              onSwipe: _step,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: arrow(
                              'picker-prev',
                              'Previous rosary',
                              Icons.chevron_left,
                              -1,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: arrow(
                              'picker-next',
                              'Next rosary',
                              Icons.chevron_right,
                              1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: m.edge)),
                    ),
                    child: Text(
                      rosaryPresets[preset] ?? preset,
                      key: const Key('picker-name'),
                      textAlign: TextAlign.center,
                      style: ink.copyWith(fontSize: 21),
                    ),
                  ),
                ],
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(child: CornerOrnaments(card: true)),
            ),
          ],
        ),
      ),
    );
  }
}
