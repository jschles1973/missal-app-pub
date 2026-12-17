// The auto-silence scheduler screen: add, change and remove times (R8.2, R8.10).

import 'package:flutter/material.dart';

import '../../ui/widgets/home_button.dart';
import '../../platform/silence.dart';
import '../../state/settings.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/surface/slide_switch.dart';

import 'silence_text.dart';
import '../../ui/widgets/screen_title.dart';

/// an end; add, remove, remove all.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.settings});

  final Settings settings;

  /// Changes rule [i] as it stands now so quick taps build; null removes it.
  void _edit(int i, SilenceRule Function(SilenceRule r)? change) =>
      settings.update((s) {
        final rules = [...s.silenceRules];
        if (change == null) {
          rules.removeAt(i);
        } else {
          rules[i] = change(rules[i]);
        }
        s.silenceRules = rules;
      });

  /// A change to time [i], checked first (R8.2); the checks are in README.md.
  Future<void> _change(
    BuildContext context,
    int i,
    SilenceRule Function(SilenceRule r) change, {
    bool timeChanged = false,
  }) async {
    final rules = settings.silenceRules;
    final next = change(rules[i]);
    if (next.start == next.end) {
      await _tell(
        context,
        'The end can\u2019t be the start',
        'A silent time has to end at a different minute from the one it '
            'starts. The time was not changed.',
      );
      return;
    }
    if (timeChanged && next.end.compareTo(next.start) < 0) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('next-day-ask'),
          title: const Text('Into the next day?'),
          content: Text(
            'This silent time starts at ${clockText(next.start)} and ends at '
            '${clockText(next.end)} the next day, ${_length(next)} later. '
            'Is that what you meant?',
          ),
          actions: [
            TextButton(
              key: const Key('next-day-no'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
            FilledButton(
              key: const Key('next-day-yes'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Yes, the next day'),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    final j = overlapping(settings.silenceRules, next, skip: i);
    if (j != null) {
      if (!context.mounted) return;
      await _tell(
        context,
        'These times overlap',
        'This change would overlap Time ${j + 1} '
            '(${ruleText(settings.silenceRules[j])}). '
            'Times can\u2019t overlap, so the change was not made.',
      );
      return;
    }
    _edit(i, (_) => next);
  }

  /// For tests: change time [i]'s start and end as the clock picker would.
  @visibleForTesting
  Future<void> changeForTest(
    BuildContext context,
    int i, {
    required String start,
    required String end,
  }) => _change(
    context,
    i,
    (r) => r.copyWith(start: start, end: end),
    timeChanged: true,
  );

  static String _length(SilenceRule r) {
    int m(String t) =>
        int.parse(t.substring(0, 2)) * 60 + int.parse(t.substring(3));
    var n = m(r.end) - m(r.start);
    if (n <= 0) n += 24 * 60;
    final h = n ~/ 60, min = n % 60;
    final hs = h == 0 ? '' : '$h hour${h == 1 ? '' : 's'}';
    final ms = min == 0 ? '' : '$min minute${min == 1 ? '' : 's'}';
    return [hs, ms].where((x) => x.isNotEmpty).join(' ');
  }

  Future<void> _tell(BuildContext context, String title, String text) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('schedule-error'),
          title: Text(title),
          content: Text(text),
          actions: [
            FilledButton(
              key: const Key('schedule-error-ok'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );

  /// The only way to clear the schedule besides each time's Remove (R8.10).
  Future<void> _removeAll(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove all times?'),
        content: const Text('Your scheduled times will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('remove-all-yes'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove all'),
          ),
        ],
      ),
    );
    if (yes == true) settings.update((s) => s.silenceRules = []);
  }

  Future<void> _time(BuildContext context, int i, bool start) async {
    final r = settings.silenceRules[i];
    final [h, m] = (start ? r.start : r.end).split(':').map(int.parse).toList();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: h, minute: m),
    );
    if (picked == null) return;
    final v =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    if (!context.mounted) return;
    await _change(
      context,
      i,
      (r) => start ? r.copyWith(start: v) : r.copyWith(end: v),
      timeChanged: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final rules = settings.silenceRules;
        return Scaffold(
          appBar: AppBar(
            leading: const NavLeading(),
            leadingWidth: NavLeading.width,
            title: const ScreenTitle('Mute Phone times'),
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              12,
              12,
              12,
              12 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // The mode on top, so times are never edited unseen (R8.21).
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: SlideSwitch<SilenceMode>(
                  key: const Key('schedule-mode'),
                  choices: const [
                    (SilenceMode.on, 'On'),
                    (SilenceMode.off, 'Off'),
                    (SilenceMode.scheduled, 'Scheduled'),
                  ],
                  selected: settings.silenceMode,
                  onChanged: (v) => settings.update((s) => s.silenceMode = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  'Your phone goes silent (Do Not Disturb) at the start time '
                  'and its sound comes back at the end time, even if the app '
                  'is closed.',
                  style: TextStyle(color: t.muted, fontSize: 14),
                ),
              ),
              for (final (i, r) in rules.indexed)
                // Each time on the theme's card (Jason).
                Padding(
                  key: Key('rule-$i'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RaisedSurface(
                    padding: const EdgeInsets.all(12),
                    child: CardInk(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A name for each time, for the overlap message.
                          Text(
                            'Time ${i + 1}',
                            key: Key('rule-$i-name'),
                            style: TextStyle(
                              color: context.material.cardMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Wrap(
                            spacing: 4,
                            children: [
                              for (var d = 0; d < 7; d++)
                                Semantics(
                                  label: dayNames[d],
                                  excludeSemantics: true,
                                  child: FilterChip(
                                    key: Key('rule-$i-day-$d'),
                                    label: Text(dayNames[d].substring(0, 1)),
                                    showCheckmark: false,
                                    selected: r.days.contains(d),
                                    onSelected: (on) => _change(
                                      context,
                                      i,
                                      (r) => r.copyWith(
                                        days: on
                                            ? {...r.days, d}
                                            : ({...r.days}..remove(d)),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton(
                                key: Key('rule-$i-start'),
                                onPressed: () => _time(context, i, true),
                                child: Text(
                                  'Silence from ${clockText(r.start)}',
                                ),
                              ),
                              OutlinedButton(
                                key: Key('rule-$i-end'),
                                onPressed: () => _time(context, i, false),
                                child: Text(
                                  'Sound back at ${clockText(r.end)}',
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.days.isEmpty
                                      ? 'Pick at least one day.'
                                      : '',
                                  style: TextStyle(color: t.rubric),
                                ),
                              ),
                              TextButton(
                                key: Key('rule-$i-remove'),
                                onPressed: () => _edit(i, null),
                                child: const Text('Remove'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (rules.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'No times yet.',
                    style: TextStyle(color: t.muted),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('add-rule'),
                onPressed: rules.length >= maxSilenceRules
                    ? null
                    : () => settings.update(
                        // No days yet, so it overlaps nothing until one is picked.
                        (s) => s.silenceRules = [
                          ...s.silenceRules,
                          SilenceRule.sunday.copyWith(days: {}),
                        ],
                      ),
                icon: const Icon(Icons.add),
                label: const Text('Add a time'),
              ),
              if (rules.length >= maxSilenceRules)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Up to $maxSilenceRules times.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.muted),
                  ),
                ),
              if (rules.isNotEmpty) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('remove-all'),
                  onPressed: () => _removeAll(context),
                  child: const Text('Remove all times'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
