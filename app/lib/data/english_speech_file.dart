// Loads the English voice settings that `make packs` puts beside the packs (R7.7, R7.10).

import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/english_speech.dart';

EnglishSpeech? _speech;

/// The settings from assets/packs/english_speech.json, read once.
Future<EnglishSpeech> loadEnglishSpeech() async =>
    _speech ??= EnglishSpeech.fromJson(
      jsonDecode(
        await rootBundle.loadString('assets/packs/english_speech.json'),
      ) as Map<String, dynamic>,
    );
