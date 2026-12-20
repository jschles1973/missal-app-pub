// The rosary screen's controls: Back / Read aloud / Next, and switching to another rosary. R23.
part of 'rosary_screen.dart';

extension _RosaryControls on _RosaryScreenState {
  /// Back, Play, Next; voice Off greys Play out; the first screen shows only Play (or Next) (Jason 2026-12-20).
  Widget _controls() {
    final silent = !sound.voiceOn;
    final back = RoundButton(
      tip: 'Back',
      icon: Icons.skip_previous,
      onTap: at > 0 ? () => _go(-1) : null,
      gap: 0,
    );
    final play = RoundButton(
      key: const Key('read-aloud'),
      tip: reader.on ? 'Pause reading' : 'Read aloud',
      icon: reader.on ? Icons.pause : Icons.play_arrow,
      onTap: silent ? null : _toggleRead,
      gap: 0,
    );
    final next = RoundButton(
      tip: 'Next',
      icon: Icons.skip_next,
      onTap: at < steps.length - 1 ? () => _go(1) : null,
      gap: 0,
    );
    Widget gap(Widget b) =>
        Padding(padding: const EdgeInsets.only(left: 28), child: b);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: at == 0 && !reader.on
          ? [silent ? next : play]
          : [back, gap(play), gap(next)],
    );
  }

  /// The notification's buttons pray along with the screen's (Build 15).
  void _wireMedia() {
    final a = MediaSession.instance.actions;
    a.play = () {
      _wasReading = true; // the notification's Play always reads
      _unmute();
    };
    a.pause = _hush;
    a.next = () => _go(1);
    a.previous = () => _go(-1);
  }

  /// Mute (Jason 2026-12-19): the voice and the sounds stop and the rosary stays on its bead until unmuted.
  void _hush() {
    if (reader.muted) return;
    _wasReading = reader.on;
    if (reader.on) _toggleRead();
    reader.muted = true;
    sound.update((_) {}); // stops the sounds without changing them
    _syncMedia();
  }

  /// Unmute: the sounds come back, and the voice and its forward motion if it was reading.
  void _unmute() {
    _set(() => reader.muted = false);
    if (_wasReading && !reader.on && sound.voiceOn) {
      _toggleRead();
    } else {
      sound.update((_) {}); // the sounds start again
    }
    _syncMedia();
  }

  /// The mute button at the top: its icon says what a press will do (Jason 2026-12-19).
  Widget _muteButton() => IconButton(
    key: const Key('rosary-mute'),
    tooltip: reader.muted ? 'Unmute and carry on' : 'Mute and pause',
    icon: Icon(reader.muted ? Icons.volume_up : Icons.volume_off),
    onPressed: reader.muted ? _unmute : _hush,
  );

  /// Leaving the app always mutes; locking the screen mutes only when set to Pause (Jason 2026-12-19).
  Future<void> _leftApp() async {
    if (!(reader.on || sound.on.values.any((v) => v)) || reader.muted) return;
    if (sound.keepOnLock && !await screenIsOn()) return;
    if (mounted) _hush();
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
    settings: widget.settings,
  );

  /// Begin Rosary: this rosary's prayers; the voice starts with Play on the first screen (Jason 2026-12-20).
  void _begin() {
    _set(() {
      steps = rosarySteps(opening: sound.opening, optional: sound.closing);
      choosing = false;
      saved = null;
    });
    RosaryProgressStore.clear();
  }

  /// Continue Previous Rosary (Jason 2026-12-20): back to the step it stopped on, that prayer from its start.
  void _continue() {
    final p = saved;
    if (p == null) return;
    _set(() {
      group = p.group;
      steps = rosarySteps(opening: {...p.opening}, optional: {...p.closing});
      at = p.at.clamp(0, steps.length - 1);
      choosing = false;
      saved = null;
    });
    _prepare();
    _syncMedia();
  }

  /// Saved at each step so the rosary can be continued; a finished rosary leaves nothing to continue.
  void _saveProgress() {
    if (at >= steps.length - 1) {
      RosaryProgressStore.clear();
      return;
    }
    final o = optionalIn(steps); // the list being prayed, not today's settings
    RosaryProgressStore.save((
      group: group,
      at: at,
      opening: o.opening,
      closing: o.closing,
    ));
  }

  /// The end (Jason 2026-12-16/20): pick the mysteries, Begin Again? goes straight into them; or Exit.
  Widget _endChoices() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mysteries case final m?) ...[
            MysteryCards(
              mysteries: m,
              group: group,
              onPick: (g) => _set(() => group = g),
            ),
            const SizedBox(height: 20),
          ],
          ActionButton(
            key: const Key('begin-again'),
            label: 'Begin Again?',
            onTap: () {
              _restart();
              _begin();
            },
          ),
          const SizedBox(height: 20),
          ActionButton(
            key: const Key('rosary-exit'),
            label: 'Exit',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
  );
}
