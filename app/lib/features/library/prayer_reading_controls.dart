// A prayer's reading controls under its title (R7.7, mock-up v3): Read in and Voices sliders side by
// side, then the Readers row of voice buttons. Every control is the option chip's height.

import 'package:flutter/material.dart';

import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/surface/slide_switch.dart';

/// The controls; the screen keeps the choices and opens the voice lists.
class PrayerReadingControls extends StatelessWidget {
  const PrayerReadingControls({
    super.key,
    required this.hasLatin,
    required this.latin,
    required this.twoVoices,
    required this.prayerVoice,
    required this.responseVoice,
    required this.onLatin,
    required this.onTwoVoices,
    required this.onPrayerVoice,
    required this.onResponseVoice,
    this.problem,
  });

  final bool hasLatin, latin, twoVoices;
  final String prayerVoice, responseVoice;
  final ValueChanged<bool> onLatin, onTwoVoices;
  final VoidCallback onPrayerVoice, onResponseVoice;

  /// Why the last reading stopped, if it failed.
  final String? problem;

  static const _height = 36.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Text(
        s,
        style: TextStyle(
          fontSize: 13,
          color: t.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    Widget column(String name, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [label(name), child],
    );
    final readIn = column(
      'Read in',
      SlideSwitch<bool>(
        key: const Key('read-in'),
        choices: const [(false, 'English'), (true, 'Latin')],
        selected: latin,
        onChanged: onLatin,
        trackHeight: _height,
      ),
    );
    final voices = column(
      'Voices',
      SlideSwitch<bool>(
        key: const Key('voices'),
        choices: const [(false, 'One voice'), (true, 'Two voices')],
        selected: twoVoices,
        onChanged: onTwoVoices,
        trackHeight: _height,
      ),
    );
    Widget chip(String key, String text, VoidCallback tap) => OptionChip(
      key: Key(key),
      label: text,
      selected: false,
      height: _height,
      onTap: tap,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: hasLatin ? readIn : voices),
            const SizedBox(width: 12),
            Expanded(child: hasLatin ? voices : const SizedBox()),
          ],
        ),
        label('Readers'),
        Row(
          children: [
            Expanded(
              child: chip(
                'prayer-voice',
                twoVoices
                    ? 'Prayer voice: $prayerVoice'
                    : 'Voice: $prayerVoice',
                onPrayerVoice,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: twoVoices
                  ? chip(
                      'response-voice',
                      'Response voice: $responseVoice',
                      onResponseVoice,
                    )
                  : const SizedBox(),
            ),
          ],
        ),
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              problem!,
              style: TextStyle(fontSize: 13, color: t.muted),
            ),
          ),
      ],
    );
  }
}
