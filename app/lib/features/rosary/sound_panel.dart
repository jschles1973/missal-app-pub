// Rosary Settings, its own page (Jason 2026-12-20): AI Voice Mode as on the launch screen, the word highlight, the
// voice and its speed; ambient music, rain, water and wind chimes with volumes and the song; the screen lock, the
// rosary's style and how the mystery's painting shows. R23, R23.14.
import 'package:flutter/material.dart';

import '../../data/rosary_sounds.dart';
import '../../platform/speech.dart';
import '../../state/rosary_sound.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/home_button.dart';
import '../../ui/widgets/screen_title.dart';
import '../../ui/widgets/settings_button.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/slide_switch.dart';
import 'customize_icon.dart';
import 'rosary_custom_screen.dart';
import 'rosary_viewer_screen.dart';
import 'rosary_views.dart';
import 'voice_mode.dart';

/// The rosary in use and how to change it (the same choice as on the launch screen).
typedef RosaryStyle = ({String Function() preset, ValueChanged<String> set});

class SoundPanel extends StatefulWidget {
  const SoundPanel({
    super.key,
    required this.sound,
    required this.sounds,
    required this.speech,
    required this.style,
    required this.changes,
    this.onSoundActive,
  });
  final RosarySound sound;
  final RosarySounds sounds;
  final Speech speech;
  final RosaryStyle style;
  final Listenable changes; // the settings and the rosary in use
  final VoidCallback?
  onSoundActive; // ensures sound playback is active when user adjusts sounds

  static Future<void> show(
    BuildContext context,
    RosarySound sound, {
    required Speech speech,
    required RosaryStyle style,
    required Listenable views,
    required Settings settings,
    VoidCallback? onSoundActive,
  }) async {
    final sounds = await RosarySounds.load();
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            leading: const NavLeading(),
            leadingWidth: NavLeading.width,
            title: const ScreenTitle('Rosary Settings'),
            actions: [SettingsIconButton(settings: settings)],
          ),
          body: SoundPanel(
            sound: sound,
            sounds: sounds,
            speech: speech,
            style: style,
            changes: Listenable.merge([sound, views]),
            onSoundActive: onSoundActive,
          ),
        ),
      ),
    );
  }

  @override
  State<SoundPanel> createState() => _SoundPanelState();
}

class _SoundPanelState extends State<SoundPanel> {
  List<VoiceInfo> voices = const [];

  RosarySound get sound => widget.sound;

  @override
  void initState() {
    super.initState();
    widget.speech
        .voices()
        .then((v) => mounted ? setState(() => voices = v) : null)
        .catchError((Object _) => null);
  }

  /// "US English · Voice 3", numbered within each language.
  String _label(VoiceInfo v) {
    final same = voices.where((x) => x.locale == v.locale).toList();
    final loc = v.locale.replaceAll('_', '-').toLowerCase();
    final lang = switch (loc) {
      'en-us' => 'US English',
      'en-gb' => 'UK English',
      'en-au' => 'Australian English',
      'en-in' => 'Indian English',
      'en-ie' => 'Irish English',
      'en-ca' => 'Canadian English',
      _ => v.locale,
    };
    return '$lang · Voice ${same.indexOf(v) + 1}';
  }

  Future<void> _sample() async {
    await widget.speech.useVoice(sound.voice);
    await widget.speech.say(
      'Hail Mary, full of grace, the Lord is with thee.',
      speed: sound.speed,
      pitch: 0.95,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final head = TextStyle(
      fontFamily: t.textFont,
      fontSize: 13,
      letterSpacing: 1.2,
      color: t.rubric,
      fontWeight: FontWeight.w600,
    );
    final ink = TextStyle(color: t.ink);
    Widget heading(String s) => Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Text(s, style: head),
    );
    Widget labelled(String label, Widget child, {double width = 92}) => Row(
      children: [
        SizedBox(
          width: width,
          child: Text(label, style: ink),
        ),
        Expanded(child: child),
      ],
    );
    return ListenableBuilder(
      listenable: widget.changes,
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('READING AND VOICE OPTIONS'),
                labelled(
                  'AI Voice Mode',
                  VoiceModeSwitch(sound: sound, note: true),
                  width: 122, // one line, as on the launch screen
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Switch(
                      key: const Key('highlight-text'),
                      value: sound.highlight,
                      onChanged: (v) => sound.update((s) => s.highlight = v),
                    ),
                    const SizedBox(width: 10),
                    Text('Highlight text', style: ink),
                  ],
                ),
                labelled('Voice', _voicePicker(ink)),
                labelled(
                  'Voice speed',
                  Slider(
                    key: const Key('voice-speed'),
                    min: 0.5,
                    max: 1.2,
                    divisions: 14,
                    value: sound.speed,
                    label: '${(sound.speed * 100).round()}%',
                    onChanged: (v) => sound.update((s) => s.speed = v),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: MarkedDivider(),
                ),
                heading('SOUNDS'),
                for (final k in soundLayers) ...[
                  _layer(k, ink),
                  if (k == 'music') _song(ink),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: MarkedDivider(),
                ),
                heading('ROSARY'),
                Row(
                  children: [
                    Text('When the screen locks:', style: ink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SlideSwitch<bool>(
                        key: const Key('lock-choice'),
                        choices: const [
                          (false, 'Pause'),
                          (true, 'Keep praying'),
                        ],
                        selected: sound.keepOnLock,
                        onChanged: (v) => sound.update((s) => s.keepOnLock = v),
                      ),
                    ),
                  ],
                ),
                labelled(
                  'Style',
                  Row(
                    children: [
                      Expanded(child: _style()),
                      RosaryCustomizeButton(
                        color: t.ink,
                        onPressed: () => RosaryCustomScreen.open(
                          context,
                          widget.style.preset(),
                        ),
                      ),
                      IconButton(
                        key: const Key('sound-full-screen'),
                        tooltip: 'See it full screen',
                        icon: const Icon(Icons.fullscreen),
                        onPressed: () => RosaryViewerScreen.open(
                          context,
                          widget.style.preset(),
                          onPreset: widget.style.set,
                        ),
                      ),
                    ],
                  ),
                ),
                labelled('Mystery art', _art()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _voicePicker(TextStyle ink) => Row(
    children: [
      Expanded(
        child: DropdownButton<String?>(
          key: const Key('voice'),
          isExpanded: true,
          value: voices.any((v) => v.name == sound.voice) ? sound.voice : null,
          items: [
            const DropdownMenuItem(value: null, child: Text('Phone default')),
            for (final v in voices)
              DropdownMenuItem(
                value: v.name,
                child: Text(_label(v), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => sound.update((s) => s.voice = v),
        ),
      ),
      IconButton(
        key: const Key('voice-sample'),
        tooltip: 'Hear this voice',
        icon: const Icon(Icons.play_circle_fill),
        onPressed: _sample,
      ),
    ],
  );

  Widget _layer(String k, TextStyle ink) => Row(
    children: [
      Switch(
        key: Key('sound-$k'),
        value: sound.on[k]!,
        onChanged: (v) {
          if (v) widget.onSoundActive?.call();
          sound.update((s) => s.on[k] = v);
        },
      ),
      const SizedBox(width: 10),
      SizedBox(width: 72, child: Text(widget.sounds.title(k), style: ink)),
      Expanded(
        child: Slider(
          key: Key('volume-$k'),
          value: sound.volume[k]!,
          onChanged: sound.on[k]!
              ? (v) {
                  widget.onSoundActive?.call();
                  sound.update((s) => s.volume[k] = v);
                }
              : null,
        ),
      ),
    ],
  );

  Widget _song(TextStyle ink) => Padding(
    padding: const EdgeInsets.only(left: 64),
    child: Row(
      children: [
        Text('Song:', style: ink),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButton<String>(
            key: const Key('music-track'),
            isExpanded: true,
            value: sound.track,
            items: [
              for (final (id, title) in widget.sounds.music)
                DropdownMenuItem(value: id, child: Text(title)),
            ],
            onChanged: (v) {
              if (v == null) return;
              widget.onSoundActive?.call();
              sound.update((s) => s.track = v);
            },
          ),
        ),
      ],
    ),
  );

  Widget _style() => DropdownButton<String>(
    key: const Key('sound-rosary-style'),
    isExpanded: true,
    value: widget.style.preset(),
    items: [
      for (final e in rosaryPresets.entries)
        DropdownMenuItem(
          value: e.key,
          child: Text('${e.value} (${e.key})', softWrap: false),
        ),
    ],
    onChanged: (id) => id == null ? null : widget.style.set(id),
  );

  Widget _art() => DropdownButton<MysteryArt>(
    key: const Key('mystery-art'),
    isExpanded: true,
    value: sound.art,
    items: const [
      DropdownMenuItem(value: MysteryArt.framed, child: Text('Framed')),
      DropdownMenuItem(value: MysteryArt.card, child: Text('Title card')),
      DropdownMenuItem(value: MysteryArt.page, child: Text('Full screen')),
    ],
    onChanged: (v) => v == null ? null : sound.update((s) => s.art = v),
  );
}
