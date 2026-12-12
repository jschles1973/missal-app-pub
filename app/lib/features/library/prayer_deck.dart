// The six round buttons floating at the foot of a prayer (R7.7, mock-up v3): Back to start, Rewind,
// Play, Stop, Fast forward and To end. Rewind and Fast forward move one sentence.

import 'package:flutter/material.dart';

import '../../state/prayer_reader.dart';
import '../../ui/widgets/round_button.dart';

/// The deck for [reader]; Play greys out while playing, Stop while stopped.
class PrayerDeck extends StatelessWidget {
  const PrayerDeck({super.key, required this.reader, required this.onPlay});

  final PrayerReader reader;

  /// Play goes through the screen, which checks the voice is there first.
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: reader,
    builder: (context, _) {
      final r = reader, some = r.pieces.isNotEmpty;
      Widget b(
        String key,
        String tip,
        IconData icon,
        VoidCallback? tap, {
        double gap = 8,
      }) => RoundButton(
        buttonKey: Key('deck-$key'),
        tip: tip,
        icon: icon,
        onTap: tap,
        gap: gap,
      );
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          b(
            'start',
            'Back to start',
            Icons.skip_previous,
            some ? r.toStart : null,
            gap: 0,
          ),
          b(
            'back',
            'Back one sentence',
            Icons.fast_rewind,
            some ? r.back : null,
          ),
          b(
            'play',
            'Play',
            Icons.play_arrow,
            some && !r.playing ? onPlay : null,
          ),
          b('stop', 'Stop', Icons.stop, r.playing ? r.stop : null),
          b(
            'forward',
            'Forward one sentence',
            Icons.fast_forward,
            some ? r.forward : null,
          ),
          b('end', 'To the end', Icons.skip_next, some ? r.toEnd : null),
        ],
      );
    },
  );
}
