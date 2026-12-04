// Every row of the Mute Phone table (R8.17, R8.19, R8.20; design §8.4).

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/mute_check.dart';

void main() {
  MuteView v(
    bool access,
    MuteMode mode, {
    bool now = false,
    bool next = false,
    MuteMode? forced,
  }) => decideMute(
    access: access,
    mode: mode,
    runningNow: now,
    hasNext: next,
    forcedFrom: forced,
  );

  void row(MuteView got, MuteMessage m, MuteTone t, MuteButton b) {
    expect(got.message, m);
    expect(got.tone, t);
    expect(got.button, b);
  }

  const plain = MuteTone.plain, sched = MuteButton.schedule;

  test('with permission (R8.19, rows 1-7)', () {
    row(v(true, MuteMode.on), MuteMessage.muteOn, plain, sched);
    row(
      v(true, MuteMode.scheduled, now: true, next: true),
      MuteMessage.mutedNow,
      plain,
      sched,
    );
    row(
      v(true, MuteMode.scheduled, next: true),
      MuteMessage.scheduledNext,
      plain,
      sched,
    );
    row(v(true, MuteMode.scheduled), MuteMessage.noTimes, plain, sched);
    row(
      v(true, MuteMode.off, now: true, next: true),
      MuteMessage.ignoredNow,
      MuteTone.caution,
      MuteButton.turnOn,
    );
    row(
      v(true, MuteMode.off, next: true),
      MuteMessage.ignoredNext,
      plain,
      MuteButton.turnOn,
    );
    row(v(true, MuteMode.off), MuteMessage.muteOff, plain, sched);
  });

  test('without permission (R8.19, rows 8-11)', () {
    row(v(false, MuteMode.off, now: true), MuteMessage.muteOff, plain, sched);
    row(
      v(false, MuteMode.off, now: true, forced: MuteMode.on),
      MuteMessage.muteOff,
      plain,
      sched,
    );
    row(
      v(false, MuteMode.off, now: true, next: true, forced: MuteMode.scheduled),
      MuteMessage.failedNow,
      MuteTone.warning,
      MuteButton.allow,
    );
    row(
      v(false, MuteMode.off, next: true, forced: MuteMode.scheduled),
      MuteMessage.futureOff,
      MuteTone.caution,
      MuteButton.allow,
    );
    row(
      v(false, MuteMode.off, forced: MuteMode.scheduled),
      MuteMessage.muteOff,
      plain,
      sched,
    );
  });

  test('missing permission forces On and Scheduled to Off (R8.17)', () {
    expect(forceOffFrom(access: false, mode: MuteMode.on), MuteMode.on);
    expect(
      forceOffFrom(access: false, mode: MuteMode.scheduled),
      MuteMode.scheduled,
    );
    expect(forceOffFrom(access: false, mode: MuteMode.off), isNull);
    expect(forceOffFrom(access: true, mode: MuteMode.on), isNull);
    expect(forcedPopup(MuteMode.on, runningNow: false), isTrue);
    expect(forcedPopup(MuteMode.scheduled, runningNow: true), isTrue);
    expect(forcedPopup(MuteMode.scheduled, runningNow: false), isFalse);
  });
}
