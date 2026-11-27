import 'dart:convert';

import 'package:flutter/services.dart';

/// One auto-silence time (R8.2): days (0 = Sunday), start and end "HH:mm"; see README.md.
class SilenceRule {
  const SilenceRule({
    required this.days,
    required this.start,
    required this.end,
  });

  final Set<int> days;
  final String start;
  final String end;

  SilenceRule copyWith({Set<int>? days, String? start, String? end}) =>
      SilenceRule(
        days: days ?? this.days,
        start: start ?? this.start,
        end: end ?? this.end,
      );

  Map<String, Object> toJson() => {
    'days': (days.toList()..sort()),
    'start': start,
    'end': end,
  };

  static SilenceRule fromJson(Map<String, Object?> j) => SilenceRule(
    days: {for (final d in j['days']! as List) d as int},
    start: j['start']! as String,
    end: j['end']! as String,
  );

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// This time's stretches from 8 days before [now] to 8 after, as Silence.kt works them out.
  Iterable<(DateTime, DateTime)> windowsAround(DateTime now) sync* {
    final s = _minutes(start), e = _minutes(end);
    for (var offset = -8; offset <= 8; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      if (!days.contains(day.weekday % 7)) continue; // 0 = Sunday
      yield (
        DateTime(day.year, day.month, day.day, 0, s),
        DateTime(day.year, day.month, day.day, 0, e > s ? e : e + 24 * 60),
      );
    }
  }

  /// Sundays, 6:00 a.m. to 1:00 p.m. (the requirement's example).
  static const sunday = SilenceRule(days: {0}, start: '06:00', end: '13:00');
}

/// What the phone allows and what the app has done (R8.12).
class SilenceStatus {
  const SilenceStatus({
    required this.access,
    required this.exactAlarms,
    required this.notifications,
    required this.silenced,
  });

  /// Do Not Disturb access, granted by the user in the phone's settings.
  final bool access;

  /// Exact alarms (Android 12+); without them the schedule may run a few minutes late.
  final bool exactAlarms;

  /// Notifications (Android 13+), for the schedule's start and end messages (R8.11).
  final bool notifications;

  /// The silencer is on: the phone's sound settings are saved and muted.
  final bool silenced;

  /// Off Android (desktop builds, tests): nothing can be silenced.
  static const unsupported = SilenceStatus(
    access: false,
    exactAlarms: false,
    notifications: false,
    silenced: false,
  );
}

/// Auto-silence on the phone (R8, design §8.1); the work is in Silence.kt, see README.md.
class SilenceService {
  const SilenceService();

  static const _channel = MethodChannel('missal/silence');

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<SilenceStatus> status() async {
    final m = await _call<Map<Object?, Object?>>('status');
    if (m == null) return SilenceStatus.unsupported;
    return SilenceStatus(
      access: m['access'] == true,
      exactAlarms: m['exactAlarms'] == true,
      notifications: m['notifications'] == true,
      silenced: m['silenced'] == true,
    );
  }

  /// Sets 'off', 'on' or 'scheduled' and acts at once (R8.5); false if not allowed.
  Future<bool> setMode(String mode) async =>
      await _call<bool>('setMode', {'mode': mode}) ?? false;

  /// Hands the schedule's times to the phone.
  Future<void> setRules(List<SilenceRule> rules) => _call<bool>('setRules', {
    'rules': jsonEncode([for (final r in rules) r.toJson()]),
  });

  /// Opens the phone's Do Not Disturb access page (R8.12).
  Future<bool> openAccess() async => await _call<bool>('openAccess') ?? false;

  /// Opens the phone's page for exact alarms (Android 12 and later).
  Future<bool> openAlarms() async => await _call<bool>('openAlarms') ?? false;

  /// Asks to show notifications, or opens the page where they are allowed.
  Future<bool> askNotifications() async =>
      await _call<bool>('askNotifications') ?? false;
}

/// The scheduled stretch covering [now], overlaps merged; null outside every time.
(DateTime, DateTime)? scheduledNow(List<SilenceRule> rules, DateTime now) {
  DateTime? from, to;
  for (final r in rules) {
    for (final (s, e) in r.windowsAround(now)) {
      if (now.isBefore(s) || !now.isBefore(e)) continue;
      if (from == null || s.isBefore(from)) from = s;
      if (to == null || e.isAfter(to)) to = e;
    }
  }
  return from == null ? null : (from, to!);
}

/// The next scheduled stretch after [now] within a week, overlaps merged; null if none.
(DateTime, DateTime)? nextScheduledSpan(List<SilenceRule> rules, DateTime now) {
  DateTime? next;
  for (final r in rules) {
    for (final (s, _) in r.windowsAround(now)) {
      if (!s.isAfter(now)) continue;
      if (next == null || s.isBefore(next)) next = s;
    }
  }
  return next == null ? null : scheduledNow(rules, next);
}

/// Index of the first time in [rules] (not [skip]) sharing a minute with [r] (R8.2), or null.
int? overlapping(List<SilenceRule> rules, SilenceRule r, {int? skip}) {
  const week = 7 * 24 * 60;
  List<(int, int)> spans(SilenceRule x) {
    final s = SilenceRule._minutes(x.start), e = SilenceRule._minutes(x.end);
    final len = e > s ? e - s : e + 24 * 60 - s;
    final out = <(int, int)>[];
    for (final d in x.days) {
      final a = d * 24 * 60 + s, b = a + len;
      if (b <= week) {
        out.add((a, b));
      } else {
        out
          ..add((a, week))
          ..add((0, b - week));
      }
    }
    return out;
  }

  final mine = spans(r);
  for (var j = 0; j < rules.length; j++) {
    if (j == skip) continue;
    for (final (a, b) in spans(rules[j])) {
      for (final (c, d) in mine) {
        if (a < d && c < b) return j;
      }
    }
  }
  return null;
}
