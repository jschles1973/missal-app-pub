// The feast card on the Missal start screen: date, celebration, Latin title and chips,
// on the theme's raised card with its corner ornaments (R1.1, R22.4, R22.6, task 10.6).

import 'package:flutter/material.dart';

import '../../domain/model.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';

/// The day's card; [status] replaces the title while the missal opens or fails.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.dateLine,
    required this.day,
    this.status,
    this.trailing,
    this.actions = const [],
  });

  final String dateLine;
  final CalendarDay? day;
  final String? status;

  /// Shown under the chips (the silence status).
  final Widget? trailing;

  /// Small square buttons at the card's top right (calendar, back to today).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final m = context.material;
    final d = day;
    final chips = d == null
        ? const <String>[]
        : [
            if (d.rank.isNotEmpty) d.rank,
            d.season,
            d.color,
            ?d.cycleLine,
            ?d.holyDayLine,
          ];
    return Stack(
      key: const Key('day-card'),
      children: [
        RaisedSurface(
          padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        dateLine,
                        key: const Key('today-date'),
                        style: TextStyle(
                          fontFamily: t.textFont,
                          fontSize: 14,
                          color: m.cardInk,
                        ),
                      ),
                    ),
                    ...actions,
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  status ?? d!.titleEn,
                  key: const Key('today-title'),
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 27,
                    height: 1.12,
                    color: m.cardInk,
                  ),
                ),
                if (d != null && d.form == 'TLM' && d.titleLa.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    d.titleLa,
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                      color: m.cardMuted,
                    ),
                  ),
                ],
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final label in chips)
                        ThemedChip(
                          label,
                          dot: label == d!.color ? _dot(t, label) : null,
                        ),
                    ],
                  ),
                ],
                if (trailing != null) ...[
                  const SizedBox(height: 6),
                  Align(alignment: Alignment.centerLeft, child: trailing),
                ],
              ],
            ),
          ),
        ),
        const Positioned.fill(child: CornerOrnaments(card: true)),
      ],
    );
  }

  // The vestment dot stays bright, so it shows on a card already in the day's color.
  Color _dot(MissalTokens t, String color) {
    final l = t.liturgical;
    return switch (color) {
      'violet' => l.violet,
      'rose' => l.rose,
      'red' => l.red,
      'black' => l.black,
      'white' || 'gold' => l.white,
      _ => l.green,
    };
  }
}
