// Auto-silence times as words: clock times, one rule, the whole schedule (R8.2).

import '../../platform/silence.dart';

const dayNames = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// "6:00 AM" from "06:00".
String clockText(String hhmm) {
  final [h, m] = hhmm.split(':').map(int.parse).toList();
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
}

/// The most times the scheduler holds (Jason, 2026-11-03).
const maxSilenceRules = 10;

/// One time as a line: "Sundays 6:00 AM to 1:00 PM".
String ruleText(SilenceRule r) {
  final days = (r.days.toList()..sort()).map((d) => '${dayNames[d]}s');
  return '${days.isEmpty ? 'No days' : days.join(', ')} '
      '${clockText(r.start)} to ${clockText(r.end)}';
}

/// For Settings: every time, one per line (Jason).
String scheduleSummary(List<SilenceRule> rules) =>
    rules.isEmpty ? 'No times yet' : rules.map(ruleText).join('\n');

/// The scheduler (R8.2, R8.10): times with days of the week, a start and
