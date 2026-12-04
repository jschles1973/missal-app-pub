// The Mute Phone check: what the Missal card says and offers, from Jason's flowchart
// (R8.15–R8.21, design §8.4, specs/mute-phone-logic.png).

/// The mode, as in Settings (R8.1); a copy so this file stays plain Dart.
enum MuteMode { off, on, scheduled }

/// How the message is colored: the card's own, caution (gold) or warning (red).
enum MuteTone { plain, caution, warning }

/// The button beside the message (R8.20).
enum MuteButton { schedule, turnOn, allow }

/// Which message the card shows (R8.19); the words are in the status widget.
enum MuteMessage {
  muteOn,
  mutedNow,
  scheduledNext,
  noTimes,
  ignoredNow,
  ignoredNext,
  muteOff,
  failedNow,
  futureOff,
}

class MuteView {
  const MuteView(this.message, this.tone, this.button);
  final MuteMessage message;
  final MuteTone tone;
  final MuteButton button;
}

/// One row of R8.19's table; [forcedFrom] is the mode the app forced to Off, if any.
MuteView decideMute({
  required bool access,
  required MuteMode mode,
  required bool runningNow,
  required bool hasNext,
  MuteMode? forcedFrom,
}) {
  const off = MuteView(
    MuteMessage.muteOff,
    MuteTone.plain,
    MuteButton.schedule,
  );
  if (!access) {
    if (forcedFrom != MuteMode.scheduled) return off;
    if (runningNow) {
      return const MuteView(
        MuteMessage.failedNow,
        MuteTone.warning,
        MuteButton.allow,
      );
    }
    if (hasNext) {
      return const MuteView(
        MuteMessage.futureOff,
        MuteTone.caution,
        MuteButton.allow,
      );
    }
    return off;
  }
  switch (mode) {
    case MuteMode.on:
      return const MuteView(
        MuteMessage.muteOn,
        MuteTone.plain,
        MuteButton.schedule,
      );
    case MuteMode.scheduled:
      return MuteView(
        runningNow
            ? MuteMessage.mutedNow
            : hasNext
            ? MuteMessage.scheduledNext
            : MuteMessage.noTimes,
        MuteTone.plain,
        MuteButton.schedule,
      );
    case MuteMode.off:
      if (runningNow) {
        return const MuteView(
          MuteMessage.ignoredNow,
          MuteTone.caution,
          MuteButton.turnOn,
        );
      }
      if (hasNext) {
        return const MuteView(
          MuteMessage.ignoredNext,
          MuteTone.plain,
          MuteButton.turnOn,
        );
      }
      return off;
  }
}

/// Without permission an On or Scheduled mode is forced to Off (R8.17); null: leave it.
MuteMode? forceOffFrom({required bool access, required MuteMode mode}) =>
    !access && mode != MuteMode.off ? mode : null;

/// The "Mute forced off" pop-up: when the mode was On, or Scheduled during a time (R8.17).
bool forcedPopup(MuteMode from, {required bool runningNow}) =>
    from == MuteMode.on || (from == MuteMode.scheduled && runningNow);
