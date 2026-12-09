import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/latin_voice.dart';
import '../domain/season_motif.dart';
import '../platform/silence.dart';

/// Light, dark, or follow the phone (R10.2).
enum ThemeChoice { auto, light, dark }

/// How the Latin Mass shows its two languages (style guide §2).
enum LatinMode { latin, english, side, stack }

/// The timeline's day titles: English, both side by side, or Latin (R6.8).
enum TimelineTitles { english, both, latin }

/// Red text in full, or short phrases only (Jason, 2026-11-05).
enum RubricMode { verbose, brief }

/// The light themes: Linen (default), Parchment, Season (the day's liturgical color).
enum LightStyle { linen, parchment, season }

/// The dark themes: Vespers (the default) and Night Chapel.
enum DarkStyle { vespers, nightChapel }

/// Auto-silence (R8.1): phone's own sound, silenced, or silenced at scheduled times.
enum SilenceMode { off, on, scheduled }

/// Every choice the person makes, kept between launches (Settings screen).
class Settings extends ChangeNotifier {
  Settings._(this._prefs);

  /// Settings that are not saved (tests).
  Settings.memory() : _prefs = null;

  static Future<Settings> load() async =>
      Settings._(await SharedPreferences.getInstance()).._read();

  final SharedPreferences? _prefs;

  ThemeChoice theme = ThemeChoice.auto;
  LightStyle lightStyle = LightStyle.linen;
  DarkStyle darkStyle = DarkStyle.vespers;
  LatinMode latinMode = LatinMode.stack;
  RubricMode rubrics = RubricMode.verbose;

  /// The diagram in the Mass screen's title card, on or off (R2.5).
  bool diagram = true;
  bool readingLine = true;

  /// The halo around the block you are on (R2.9, R3.18).
  bool glow = true;

  /// Each run of silent prayers shown as one line (R2.7, R3.17).
  bool collapseSilent = false;

  /// The reading line's place, as a fraction of the text area's height.
  double lineAt = 0.28;
  bool keepScreenOn = true;

  /// Calendar timeline: every date rather than key days (R6.8).
  bool timelineAll = false;

  /// The month view's picked-day title in Latin, for the Latin Mass (Jason).
  bool monthLatin = false;
  TimelineTitles timelineTitles = TimelineTitles.english;

  /// 'OF' (modern Mass) or 'TLM' (Latin Mass, 1962).
  String form = 'OF';

  /// The kind of Latin Mass: 'low', 'high' or 'solemn' (R1.2).
  String kind = 'low';

  /// Auto-silence and its schedule (R8).
  SilenceMode silenceMode = SilenceMode.off;
  List<SilenceRule> silenceRules = [SilenceRule.sunday];

  /// The mode the app forced to Off for want of permission (R8.17); null if none.
  SilenceMode? muteForcedFrom;

  /// A "Mute forced off" pop-up waiting for the Missal card to show it; not saved.
  bool forcedNotice = false;

  /// The Season theme's color, set by the home screen or Calendar; not saved.
  String seasonColor = 'green';

  /// The Season theme's branch for the same day (R22.5); not saved.
  SeasonMotif seasonMotif = SeasonMotif.olive;

  /// The prayers' Latin voices, by id: the prayer voice and the response voice (R7.8).
  String latinPrayerVoice = defaultPrayerVoice,
      latinResponseVoice = defaultResponseVoice;

  /// The prayers' English phone voices, by id (R7.10).
  String englishPrayerVoice = 'man', englishResponseVoice = 'woman';

  /// A prayer is read in Latin (else English), by one voice or two (R7.7, R7.9).
  bool readInLatin = true, twoVoices = false;

  /// Each Latin voice's speed and reverb, shared by all prayers (R7.8).
  final Map<String, VoiceTuning> voiceTuning = {};

  VoiceTuning tuningOf(String voice) => voiceTuning[voice] ?? plainTuning;

  /// Prayer text size in points; null means the theme's default.
  double? textSize;

  /// Last pick per choice group (R3.13), e.g. 'of.sanct.11-02.gospel' -> 'gospel~3'.
  final Map<String, String> picks = {};

  /// Remembers [key] for [group]; no listeners told, the Mass screen redraws itself.
  void pick(String group, String key) {
    picks[group] = key;
    _prefs?.setString('picks', jsonEncode(picks));
  }

  /// Saves the reading line's place; no listeners told, the Mass screen moves it.
  void saveLineAt() => _prefs?.setDouble('lineAt', lineAt);

  void _read() {
    final p = _prefs!;
    theme = ThemeChoice.values.asNameMap()[p.getString('theme')] ?? theme;
    lightStyle =
        LightStyle.values.asNameMap()[p.getString('lightStyle')] ?? lightStyle;
    darkStyle =
        DarkStyle.values.asNameMap()[p.getString('darkStyle')] ?? darkStyle;
    latinMode =
        LatinMode.values.asNameMap()[p.getString('latinMode')] ?? latinMode;
    // An old floating or in-text choice reads as on (R2.5).
    diagram = p.getString('diagram') != 'off';
    rubrics = RubricMode.values.asNameMap()[p.getString('rubrics')] ?? rubrics;
    readingLine = p.getBool('readingLine') ?? readingLine;
    keepScreenOn = p.getBool('keepScreenOn') ?? keepScreenOn;
    timelineAll = p.getBool('timelineAll') ?? timelineAll;
    monthLatin = p.getBool('monthLatin') ?? monthLatin;
    timelineTitles =
        TimelineTitles.values.asNameMap()[p.getString('timelineTitles')] ??
        timelineTitles;
    form = p.getString('form') ?? form;
    kind = p.getString('kind') ?? kind;
    latinPrayerVoice = p.getString('latinPrayerVoice') ?? latinPrayerVoice;
    latinResponseVoice =
        p.getString('latinResponseVoice') ?? latinResponseVoice;
    englishPrayerVoice =
        p.getString('englishPrayerVoice') ?? englishPrayerVoice;
    englishResponseVoice =
        p.getString('englishResponseVoice') ?? englishResponseVoice;
    readInLatin = p.getBool('readInLatin') ?? readInLatin;
    twoVoices = p.getBool('twoVoices') ?? twoVoices;
    _readTuning(p.getString('voiceTuning'));
    silenceMode = switch (p.getString('silenceMode')) {
      'on' => SilenceMode.on,
      'scheduled' || 'schedule' => SilenceMode.scheduled,
      _ => SilenceMode.off,
    };
    muteForcedFrom = SilenceMode.values.asNameMap()[p.getString('muteForced')];
    try {
      final rules = p.getString('silenceRules');
      if (rules != null) {
        silenceRules = [
          for (final r in jsonDecode(rules) as List)
            SilenceRule.fromJson((r as Map).cast<String, Object?>()),
        ];
      }
    } on Object {
      // A damaged value: keep the default rule.
    }
    textSize = p.getDouble('textSize');
    lineAt = p.getDouble('lineAt') ?? lineAt;
    glow = p.getBool('glow') ?? glow;
    collapseSilent = p.getBool('collapseSilent') ?? collapseSilent;
    try {
      final saved = jsonDecode(p.getString('picks') ?? '{}') as Map;
      picks.addAll(saved.map((k, v) => MapEntry('$k', '$v')));
    } on FormatException {
      // A damaged value: start over.
    }
  }

  void update(void Function(Settings s) change) {
    change(this);
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    p.setString('theme', theme.name);
    p.setString('lightStyle', lightStyle.name);
    p.setString('darkStyle', darkStyle.name);
    p.setString('latinMode', latinMode.name);
    p.setString('diagram', diagram ? 'top' : 'off');
    p.setString('rubrics', rubrics.name);
    p.setBool('glow', glow);
    p.setBool('collapseSilent', collapseSilent);
    p.setBool('readingLine', readingLine);
    p.setBool('keepScreenOn', keepScreenOn);
    p.setBool('timelineAll', timelineAll);
    p.setBool('monthLatin', monthLatin);
    p.setString('timelineTitles', timelineTitles.name);
    p.setString('form', form);
    p.setString('kind', kind);
    p.setString('latinPrayerVoice', latinPrayerVoice);
    p.setString('latinResponseVoice', latinResponseVoice);
    p.setString('englishPrayerVoice', englishPrayerVoice);
    p.setString('englishResponseVoice', englishResponseVoice);
    p.setBool('readInLatin', readInLatin);
    p.setBool('twoVoices', twoVoices);
    p.setString(
      'voiceTuning',
      jsonEncode({
        for (final e in voiceTuning.entries)
          e.key: [e.value.speed, e.value.reverb],
      }),
    );
    p.setString('silenceMode', silenceMode.name);
    p.setString(
      'silenceRules',
      jsonEncode([for (final r in silenceRules) r.toJson()]),
    );
    if (muteForcedFrom == null) {
      p.remove('muteForced');
    } else {
      p.setString('muteForced', muteForcedFrom!.name);
    }
    if (textSize == null) {
      p.remove('textSize');
    } else {
      p.setDouble('textSize', textSize!);
    }
  }

  void _readTuning(String? saved) {
    try {
      for (final e in (jsonDecode(saved ?? '{}') as Map).entries) {
        final v = e.value as List;
        voiceTuning['${e.key}'] = (
          speed: (v[0] as num).toDouble(),
          reverb: (v[1] as num).toDouble(),
        );
      }
    } on Object {
      // A damaged value: every voice as made.
    }
  }
}
