import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// The diagram during Mass (R5.3, R5.6): none, solid, see-through, in the text, in the header.
enum DiagramMode { off, float, see, inText, top }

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
  DiagramMode diagram = DiagramMode.float;

  /// Floating diagram see-through; kept while docked so it floats the same way (Jason).
  bool diagramSee = false;

  /// Floating diagram's last spot as fractions of its room (0 left/top); null: the corner.
  double? diagramX, diagramY;
  bool readingLine = true;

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

  /// Remember where the floating diagram was left. Listeners are not told.
  void saveDiagramAt(double x, double y) {
    diagramX = x;
    diagramY = y;
    _prefs?.setDouble('diagramX', x);
    _prefs?.setDouble('diagramY', y);
  }

  void _read() {
    final p = _prefs!;
    theme = ThemeChoice.values.asNameMap()[p.getString('theme')] ?? theme;
    lightStyle =
        LightStyle.values.asNameMap()[p.getString('lightStyle')] ?? lightStyle;
    darkStyle =
        DarkStyle.values.asNameMap()[p.getString('darkStyle')] ?? darkStyle;
    latinMode =
        LatinMode.values.asNameMap()[p.getString('latinMode')] ?? latinMode;
    diagram = DiagramMode.values.asNameMap()[p.getString('diagram')] ?? diagram;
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
    diagramX = p.getDouble('diagramX');
    diagramY = p.getDouble('diagramY');
    diagramSee = p.getBool('diagramSee') ?? diagramSee;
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
    p.setString('diagram', diagram.name);
    p.setString('rubrics', rubrics.name);
    p.setBool('diagramSee', diagramSee);
    p.setBool('readingLine', readingLine);
    p.setBool('keepScreenOn', keepScreenOn);
    p.setBool('timelineAll', timelineAll);
    p.setBool('monthLatin', monthLatin);
    p.setString('timelineTitles', timelineTitles.name);
    p.setString('form', form);
    p.setString('kind', kind);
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
}
