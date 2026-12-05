// Loads the Latin respelling rules that `make packs` puts beside the packs (R18.12, R7.7).

import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/latin_respelling.dart';

RespellingRules? _rules;

/// The rules from assets/packs/latin_respelling.json, read once.
Future<RespellingRules> loadRespellingRules() async =>
    _rules ??= RespellingRules.fromJson(
      jsonDecode(
        await rootBundle.loadString('assets/packs/latin_respelling.json'),
      ) as Map<String, dynamic>,
    );
