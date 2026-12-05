// Church Latin respelled for a phone voice's own language, word by word, so the voice says it
// right and the highlight can find each Latin word (R18.12, task 11.1; design §7.4).
// The rules are data: content/rules/latin_respelling.yaml, shipped as latin_respelling.json.

/// One Latin word and what the phone voice is given to say for it.
class SpokenWord {
  const SpokenWord(this.latin, this.spoken);
  final String latin;
  final String spoken;
}

/// The rules of latin_respelling.json, ready to use.
class RespellingRules {
  RespellingRules._(this._base, this._langs);

  /// Reads the decoded latin_respelling.json.
  factory RespellingRules.fromJson(Map<String, dynamic> json) {
    final langs = <String, _Language>{};
    (json['languages'] as Map<String, dynamic>).forEach((code, v) {
      langs[code] = _Language.fromJson(v as Map<String, dynamic>);
    });
    return RespellingRules._(_rules(json['church_latin']), langs);
  }

  final List<_Rule> _base;
  final Map<String, _Language> _langs;

  /// Language codes with rules, such as ca, es and ro.
  Iterable<String> get languages => _langs.keys;

  /// [latin] respelled for [language] ("ca" or "ca-ES"); other languages get step 1 only.
  List<SpokenWord> respell(String latin, String language) {
    final lang = _langs[language.split(RegExp('[-_]')).first.toLowerCase()];
    return [
      for (final w in latin.split(RegExp(r'\s+')).where((w) => w.isNotEmpty))
        SpokenWord(w, _word(w, lang)),
    ];
  }

  /// The whole line as the voice reads it.
  String respellLine(String latin, String language) =>
      respell(latin, language).map((w) => w.spoken).join(' ');

  String _word(String token, _Language? lang) {
    final m = _token.firstMatch(token);
    if (m == null) return token;
    final latin = m.group(2)!;
    final cap = latin[0] != latin[0].toLowerCase();
    var w = _apply(_base, latin.toLowerCase());
    if (lang != null) {
      for (final e in lang.endings) {
        if (latin.toLowerCase().endsWith(e.latinEnding)) w = e.rule.apply(w);
      }
      w = lang.words[_plain(w)] ?? w;
      w = _apply(lang.letters, w);
    }
    if (cap) w = w[0].toUpperCase() + w.substring(1);
    return '${m.group(1)}$w${m.group(3)}';
  }
}

class _Language {
  _Language(this.endings, this.words, this.letters);

  factory _Language.fromJson(Map<String, dynamic> j) => _Language(
    [
      for (final e in j['endings'] as List)
        _Ending(e[0] as String, _Rule(e[1] as String, e[2] as String)),
    ],
    {
      for (final e in (j['words'] as Map<String, dynamic>).entries)
        e.key: e.value as String,
    },
    _rules(j['letters']),
  );

  final List<_Ending> endings;
  final Map<String, String> words;
  final List<_Rule> letters;
}

class _Ending {
  _Ending(this.latinEnding, this.rule);
  final String latinEnding;
  final _Rule rule;
}

class _Rule {
  _Rule(String pattern, this.replacement)
    : pattern = RegExp(pattern, unicode: true);
  final RegExp pattern;
  final String replacement;

  String apply(String s) => s.replaceAllMapped(
    pattern,
    (m) => replacement.replaceAllMapped(
      _group,
      (g) => m.group(int.parse(g.group(1)!)) ?? '',
    ),
  );
}

final _group = RegExp(r'\$(\d)');
final _token = RegExp(
  r"^([^\p{L}]*)(\p{L}+(?:[-'’]\p{L}+)*)([^\p{L}]*)$",
  unicode: true,
);

List<_Rule> _rules(Object? list) => [
  for (final r in (list as List? ?? const []))
    _Rule(r[0] as String, r[1] as String),
];

String _apply(List<_Rule> rules, String s) =>
    rules.fold(s, (acc, r) => r.apply(acc));

const _accents = {
  'à': 'a', 'á': 'a', 'è': 'e', 'é': 'e', 'ì': 'i', 'í': 'i', //
  'ò': 'o', 'ó': 'o', 'ù': 'u', 'ú': 'u', 'ý': 'y',
};

String _plain(String w) =>
    w.toLowerCase().split('').map((c) => _accents[c] ?? c).join();
