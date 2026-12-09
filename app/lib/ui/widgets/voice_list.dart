// The list of voices for one language, used by the prayer screen and Settings (R7.8, task M20):
// a choice dot, name and kind in the theme's text colors, a sample button; the chosen row's sliders.

import 'package:flutter/material.dart';

import '../../domain/latin_voice.dart';
import '../theme/materials.dart';
import '../theme/tokens.dart';
import 'surface/level_slider.dart';

/// One voice in the list.
class VoiceChoice {
  const VoiceChoice(this.id, this.name, this.kind);
  final String id, name, kind;
}

/// Speed 0.7–1.3 on the slider's 0–1, 1.0 in the middle.
double speedLevel(double speed) => ((speed - .7) / .6).clamp(0, 1);
double levelSpeed(double level) => .7 + .6 * level;

/// Opens [VoiceList] as a sheet titled [title].
Future<void> showVoiceList(
  BuildContext context, {
  required String title,
  required List<VoiceChoice> voices,
  required String selected,
  required ValueChanged<String> onPick,
  required ValueChanged<String> onSample,
  VoiceTuning Function(String id)? tuning,
  void Function(String id, VoiceTuning tuning)? onTune,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
  ),
  builder: (c) => SafeArea(
    child: SingleChildScrollView(
      child: VoiceList(
        title: title,
        voices: voices,
        selected: selected,
        onPick: onPick,
        onSample: onSample,
        tuning: tuning,
        onTune: onTune,
      ),
    ),
  ),
);

/// The voices as a choice list; with [tuning], the chosen row shows Speed and Reverb.
class VoiceList extends StatefulWidget {
  const VoiceList({
    super.key,
    required this.title,
    required this.voices,
    required this.selected,
    required this.onPick,
    required this.onSample,
    this.tuning,
    this.onTune,
  });

  final String title, selected;
  final List<VoiceChoice> voices;
  final ValueChanged<String> onPick, onSample;
  final VoiceTuning Function(String id)? tuning;
  final void Function(String id, VoiceTuning tuning)? onTune;

  @override
  State<VoiceList> createState() => _VoiceListState();
}

class _VoiceListState extends State<VoiceList> {
  late String _picked = widget.selected;
  final _tuned = <String, VoiceTuning>{};

  VoiceTuning _tuning(String id) =>
      _tuned[id] ?? widget.tuning?.call(id) ?? plainTuning;

  void _tune(String id, VoiceTuning t, {bool done = false}) {
    setState(() => _tuned[id] = t);
    if (done) widget.onTune?.call(id, t);
  }

  void _pick(String id) {
    setState(() => _picked = id);
    widget.onPick(id);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 20,
              color: t.ink,
            ),
          ),
          RadioGroup<String>(
            groupValue: _picked,
            onChanged: (id) => _pick(id!),
            child: Column(children: [for (final v in widget.voices) _row(v)]),
          ),
        ],
      ),
    );
  }

  Widget _row(VoiceChoice v) {
    final t = context.tokens;
    final open = v.id == _picked && widget.tuning != null;
    final tune = _tuning(v.id);
    return SizedBox(
      key: Key('voice-${v.id}'),
      height: open ? 72 : 60,
      child: InkWell(
        onTap: () => _pick(v.id),
        child: Padding(
          padding: EdgeInsets.only(left: 4, right: 4, top: open ? 10 : 0),
          child: Row(
            children: [
              Radio<String>(
                value: v.id,
                activeColor: context.material.activeLo,
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 64,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.name, style: TextStyle(fontSize: 14, color: t.ink)),
                    Text(
                      v.kind,
                      style: TextStyle(fontSize: 12, color: t.muted),
                    ),
                  ],
                ),
              ),
              if (open) ...[
                Expanded(
                  child: LevelSlider(
                    key: const Key('voice-speed'),
                    label: 'Speed',
                    value: speedLevel(tune.speed),
                    onChanged: (l) => _tune(v.id, (
                      speed: levelSpeed(l),
                      reverb: tune.reverb,
                    )),
                    onChangeEnd: (_) => _tune(v.id, _tuning(v.id), done: true),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: LevelSlider(
                    key: const Key('voice-reverb'),
                    label: 'Reverb',
                    value: tune.reverb,
                    onChanged: (l) =>
                        _tune(v.id, (speed: tune.speed, reverb: l)),
                    onChangeEnd: (_) => _tune(v.id, _tuning(v.id), done: true),
                  ),
                ),
                const SizedBox(width: 4),
              ] else
                const Spacer(),
              IconButton(
                key: Key('voice-sample-${v.id}'),
                tooltip: 'Hear ${v.name}',
                onPressed: () => widget.onSample(v.id),
                icon: Icon(Icons.volume_up_outlined, color: t.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
