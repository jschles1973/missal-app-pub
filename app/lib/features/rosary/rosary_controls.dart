// The rosary screen's controls: Back / Read aloud / Next, and switching to another rosary. R23.
part of 'rosary_screen.dart';

extension _RosaryControls on _RosaryScreenState {
  Widget _controls() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      RoundButton(
        tip: 'Back',
        icon: Icons.skip_previous,
        onTap: at > 0 ? () => _go(-1) : null,
        gap: 0,
      ),
      RoundButton(
        key: const Key('read-aloud'),
        tip: reader.on ? 'Pause reading' : 'Read aloud',
        icon: reader.on ? Icons.pause : Icons.play_arrow,
        onTap: _toggleRead,
        gap: 28,
      ),
      RoundButton(
        tip: 'Next',
        icon: Icons.skip_next,
        onTap: at < steps.length - 1 ? () => _go(1) : null,
        gap: 28,
      ),
    ],
  );

  /// The notification's buttons pray along with the screen's (Build 15).
  void _wireMedia() {
    final a = MediaSession.instance.actions;
    a.play = () {
      reader.muted = false;
      if (!reader.on) _toggleRead();
      _syncMedia();
    };
    a.pause = () {
      if (reader.on) _toggleRead();
      reader.muted = true;
      sound.update((_) {}); // stops the sounds without changing them
      _syncMedia();
    };
    a.next = () => _go(1);
    a.previous = () => _go(-1);
  }

  void _unwireMedia() {
    final a = MediaSession.instance.actions;
    a.play = a.pause = a.next = a.previous = null;
    MediaSession.instance.hide();
  }

  /// The notification and lock screen (Build 15): playing while reading or any sound is on.
  void _syncMedia() {
    final playing =
        (reader.on || sound.on.values.any((v) => v)) && !reader.muted;
    final key = '$playing|${step.label}|${step.mystery}';
    if (key == _mediaKey) return;
    _mediaKey = key;
    final m = mysteries;
    final sub = m == null || step.mystery == 0
        ? ''
        : m.mystery(group, step.mystery).name;
    MediaSession.instance.show(
      playing: playing,
      title: step.label.isEmpty ? 'Rosary' : step.label,
      subtitle: sub,
    );
  }

  /// Another rosary, chosen in the sound panel (Jason 2026-12-16): drop its pictures and draw the new one.
  void _setPreset(String id) {
    if (id == views.preset) return;
    _set(() {
      old = null;
      phase = 0;
      _trans++;
    });
    views.reset(preset: id).then((_) => _prepare());
  }

  /// The rosary settings panel (the slider icon, and More Settings on the launch screen, Jason 2026-12-18).
  void _openSettings() => SoundPanel.show(
    context,
    sound,
    speech: reader.speech,
    style: (preset: () => views.preset, set: _setPreset),
    views: views,
  );

  /// Begin Rosary: this rosary's prayers; with AI Voice Mode on, the voice starts at once (Jason 2026-12-18).
  void _begin() {
    _set(() {
      steps = rosarySteps(opening: sound.opening, optional: sound.closing);
      choosing = false;
    });
    if (sound.voiceOn && !reader.on) _toggleRead();
  }
}
