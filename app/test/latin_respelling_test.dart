// Latin respelled for the Catalan, Spanish and Romanian phone voices: the ten sample lines
// give the spellings Jason locked by ear (R18.12, task 11.1).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/latin_respelling.dart';

// Built from content/rules/latin_respelling.yaml by `make packs`.
RespellingRules _load() => RespellingRules.fromJson(
  jsonDecode(File('assets/packs/latin_respelling.json').readAsStringSync())
      as Map<String, dynamic>,
);

const _latin = [
  'Dóminus vobíscum. Et cum spíritu tuo.',
  'Introíbo ad altáre Dei. Ad Deum, qui lætíficat juventútem meam.',
  'Glória in excélsis Deo. Et in terra pax homínibus bonæ voluntátis.',
  'Kýrie, eléison. Christe, eléison.',
  'Sanctus, Sanctus, Sanctus Dóminus Deus Sábaoth. Pleni sunt cæli et terra glória tua. Hosánna in excélsis.',
  'Pater noster, qui es in cælis: sanctificétur nomen tuum.',
  'Agnus Dei, qui tollis peccáta mundi: miserére nobis.',
  'Dómine, non sum dignus, ut intres sub tectum meum: sed tantum dic verbo, et sanábitur ánima mea.',
  'Súscipe, sancte Pater, omnípotens ætérne Deus, hanc immaculátam hóstiam.',
  'Ite, missa est. Deo grátias.',
];

const _catalan = [
  'Dòminus vobìscum. Et cum spìritu tuo.',
  'Introìbo ad altàre Dei. Ad Deum, qwi letìficat iuventùtem meam.',
  'Glòria in ecscèlsis Deo. Et in terra pacs omìnibus bonay voluntàtis.',
  'Chìrie, eelèison. Criste, eelèison.',
  'Sanctus, Sanctus, Sanctus Dòminus Deus Sàbaot. Pleni sunt celi et terra glòria tua. Osànna in ecscèlsis.',
  'Paterr nosterr, qwi es in celis: sanctificètur nomen tuum.',
  'Agnus Dei, qwi tollis peccàta mundi: miserère nobis.',
  'Dòmine, non sum dignus, ut intres sub tectum meum: sed tantum dic verbo, et sanàbitur ànima mea.',
  'Sùscipe, sancte Paterr, omnìpotens etèrne Deus, anc immaculàtam òstiam.',
  'Ite, missa est. Deo gràzias.',
];
const _spanish = [
  'Dòminus vobìscum. Et cum spìritu tuo.',
  'Introìbo ad altàre Dei. Ad Deum, quwi letìficat iuventùtem meam.',
  'Glòria in ecscèlsis Deo. Et in terra pacs omìnibus bone voluntàtis.',
  'Kýrieh, elèison. Criste, elèison.',
  'Sanctus, Sanctus, Sanctus Dòminus Deus Sàbaot. Pleni sunt cheli et terra glòria tua. Osànna in ecscèlsis.',
  'Pater noster, quwi es in chelis: sanctifi-chètur nomen tuum.',
  'Agnus Dei, quwi tollis peccàta mundi: miserère nobis.',
  'Dòmine, non sum dignus, ut intres sub tectum meum: sed tantum dic verbo, et sanàbitur ànima mea.',
  'Sùscipe, sancte Pater, omnìpotens etèrne Deus, anck immaculàtam òstiam.',
  'Ite, missa est. Deo gràtzias.',
];
const _romanian = [
  'Dòminus vobìscum. Et cum spìritu tuo.',
  'Introìbo ad altàre Dei. Ad Deum, qui letìficat iuventùtem meam.',
  'Glòria in ecscèlsis Deo. Et in terra pacs omìnibus bone voluntàtis.',
  'Chìrie, elèison. Criste, elèison.',
  'Sanctus, Sanctus, Sanctus Dòminus Deus Sàbaot. Pleni sunt celi et terra glòria tua. Osànna in ecscèlsis.',
  'Pater noster, qui es in celis: sanctificètur nomen tuoum.',
  'Anyus Dei, qui tollis peccàta mundi: miserère nobis.',
  'Dòmine, non suum dinyus, ut intres sub tectum meum: sed tantum dic verbo, et sanàbitur ànima mea.',
  'Sùshipe, sancte Pater, omnìpotens etèrne Deus, anc immaculàtam òstiam.',
  'Ite, missa est. Deo gràtzias.',
];

void main() {
  final rules = _load();

  for (final (code, want) in [
    ('ca-ES', _catalan),
    ('es-ES', _spanish),
    ('ro-RO', _romanian),
  ]) {
    test('the ten sample lines in $code', () {
      for (var i = 0; i < _latin.length; i++) {
        expect(
          rules.respellLine(_latin[i], code),
          want[i],
          reason: 'line ${i + 1}',
        );
      }
    });
  }

  test('each respelled word keeps its Latin word', () {
    final words = rules.respell('Pater noster, qui es in cælis:', 'ca');
    expect(words.map((w) => w.latin), [
      'Pater',
      'noster,',
      'qui',
      'es',
      'in',
      'cælis:',
    ]);
    expect(words.map((w) => w.spoken), [
      'Paterr',
      'nosterr,',
      'qwi',
      'es',
      'in',
      'celis:',
    ]);
  });

  test('a language without rules gets the Italian-style Church Latin', () {
    expect(
      rules.respellLine('Quia tu solus Sanctus. Mihi', 'it'),
      'Quia tu solus Sanctus. Michi',
    );
  });

  test('Catalan, Spanish and Romanian have rules', () {
    expect(rules.languages, containsAll(['ca', 'es', 'ro']));
  });
}
