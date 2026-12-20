// The rosary's settings (Jason 2026-12-16): read-aloud mode and voice speed; ambient layers (music, rain, water,
// wind chimes), each on/off with its own volume, and which music track; optional opening and closing prayers; saved. R23.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone reads everything and moves on by itself, or reads the leader's part and waits for you.
enum ReadMode { all, lead }

/// How the mystery's painting shows (Jason 2026-12-17): in its gilt frame, as the title card's wash, or full screen.
enum MysteryArt { framed, card, page }

/// The ambient layers, in the panel's order.
const soundLayers = ['music', 'rain', 'water', 'chimes'];

class RosarySound extends ChangeNotifier {
  ReadMode mode = ReadMode.all;
  double speed = 0.8; // slower than normal, for a reverent pace
  String track = 'leberch-calm';
  final on = {for (final k in soundLayers) k: false};
  // Jason's blend (VLC levels, 2026-12-16): chimes 77 %, water 46 %, rain 70 %
  final volume = {'music': 0.6, 'rain': 0.7, 'water': 0.46, 'chimes': 0.77};
  final closing =
      <String>{}; // optional closing prayers switched on (core pack ids)
  final opening = <String>{}; // optional opening prayers switched on
  bool intentions =
      false; // say "for an increase in faith" etc. before the three Aves
  MysteryArt art = MysteryArt.card;
  bool highlight = true; // a box around the word being read (Jason 2026-12-17)
  bool voiceOn = false; // AI Voice Mode: Off = silent, you move on yourself (Jason 2026-12-18); else [mode]
  bool keepOnLock = false; // "When the screen locks": Pause (false) or Keep praying (Jason 2026-12-19)
  String? voice; // the phone voice's name; null = the phone's default
  SharedPreferences? _prefs;

  /// Reads the saved values and saves changes from now on.
  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    mode = ReadMode.values.asNameMap()[p.getString('rosaryReadMode')] ?? mode;
    speed = p.getDouble('rosarySpeed') ?? speed;
    track = p.getString('rosaryTrack') ?? track;
    for (final k in soundLayers) {
      on[k] = p.getBool('rosarySound.$k') ?? on[k]!;
      volume[k] = p.getDouble('rosaryVolume.$k') ?? volume[k]!;
    }
    closing.addAll(p.getStringList('rosaryClosing') ?? const []);
    opening.addAll(p.getStringList('rosaryOpening') ?? const []);
    intentions = p.getBool('rosaryIntentions') ?? intentions;
    art = MysteryArt.values.asNameMap()[p.getString('rosaryArt')] ?? art;
    highlight = p.getBool('rosaryHighlight') ?? highlight;
    voiceOn = p.getBool('rosaryVoiceOn') ?? voiceOn;
    keepOnLock = p.getBool('rosaryKeepOnLock') ?? keepOnLock;
    voice = p.getString('rosaryVoice');
    notifyListeners();
  }

  void update(void Function(RosarySound s) change) {
    change(this);
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    p.setString('rosaryReadMode', mode.name);
    p.setDouble('rosarySpeed', speed);
    p.setString('rosaryTrack', track);
    p.setStringList('rosaryClosing', closing.toList());
    p.setStringList('rosaryOpening', opening.toList());
    p.setBool('rosaryIntentions', intentions);
    p.setString('rosaryArt', art.name);
    p.setBool('rosaryHighlight', highlight);
    p.setBool('rosaryVoiceOn', voiceOn);
    p.setBool('rosaryKeepOnLock', keepOnLock);
    final v = voice;
    v == null ? p.remove('rosaryVoice') : p.setString('rosaryVoice', v);
    for (final k in soundLayers) {
      p.setBool('rosarySound.$k', on[k]!);
      p.setDouble('rosaryVolume.$k', volume[k]!);
    }
  }
}
