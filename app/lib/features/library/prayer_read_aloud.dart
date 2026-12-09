// A prayer screen's reading aloud (R7.7–R7.10, task M20): keeps the reader, builds the controls for
// the page and floats the deck over it. Latin uses the app's voices, English the phone's.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/english_speech_file.dart';
import '../../domain/english_speech.dart';
import '../../domain/latin_voice.dart';
import '../../domain/model.dart';
import '../../domain/spoken_pieces.dart';
import '../../platform/speech.dart';
import '../../state/latin_speech.dart';
import '../../state/prayer_reader.dart';
import '../../state/settings.dart';
import '../../ui/widgets/voice_list.dart';
import 'prayer_deck.dart';
import 'prayer_reading_controls.dart';

const latinSample = 'Pater noster, qui es in cælis, sanctificétur nomen tuum.';
const englishSample =
    'Glory be to the Father, and to the Son, and to the Holy Spirit.';

/// Builds the page with [builder], given the controls to put under the title; the deck floats below.
class PrayerReadAloud extends StatefulWidget {
  const PrayerReadAloud({
    super.key,
    required this.prayer,
    required this.settings,
    required this.builder,
    this.speech,
    this.latin,
  });

  final Prayer prayer;
  final Settings settings;
  final Widget Function(BuildContext context, Widget controls) builder;

  /// The phone's English speech and the app's Latin speech; tests pass stand-ins.
  final Speech? speech;
  final Future<LatinSpeech> Function()? latin;

  @override
  State<PrayerReadAloud> createState() => _PrayerReadAloudState();
}

class _PrayerReadAloudState extends State<PrayerReadAloud> {
  late final Speech _speech = widget.speech ?? Speech();
  final _reader = PrayerReader();
  LatinSpeech? _latin;
  EnglishSpeech? _english;
  String? _loaded, _problem;

  Settings get _s => widget.settings;
  bool get _hasLatin => widget.prayer.lines.any((l) => l.la.isNotEmpty);
  bool get _inLatin => _s.readInLatin && _hasLatin;

  @override
  void initState() {
    super.initState();
    _s.addListener(_reload);
    loadEnglishSpeech().then((e) {
      _english = e;
      _reload();
    });
    (widget.latin ?? LatinSpeech.load)().then((l) {
      _latin = l;
      _reload();
    }, onError: (Object e) => _fail('The Latin voices could not load: $e'));
  }

  @override
  void dispose() {
    _s.removeListener(_reload);
    _reader.stop();
    _latin?.stop();
    _speech.stop();
    super.dispose();
  }

  void _fail(String why) {
    if (mounted) setState(() => _problem = why);
  }

  // Reloads the reader only when the language, the voices or their number change.
  void _reload() {
    if (!mounted) return;
    final key = [
      _inLatin,
      _s.twoVoices,
      _s.latinPrayerVoice,
      _s.latinResponseVoice,
      _s.englishPrayerVoice,
      _s.englishResponseVoice,
      _latin != null,
      _english != null,
    ].join('|');
    if (key == _loaded) return setState(() {});
    final lines = prayerLines(
      widget.prayer,
      latin: _inLatin,
      twoVoices: _s.twoVoices,
    );
    final latin = _latin, english = _english;
    if (_inLatin && latin != null) {
      final v = latin.voices;
      _loaded = key;
      _reader.load(
        spokenPieces(lines, sentence: v.sentencePause, line: v.linePause),
        LatinPieceVoice(
          latin,
          v.byId(_s.latinPrayerVoice),
          v.byId(_s.latinResponseVoice, fallback: defaultResponseVoice),
          _s.tuningOf,
        ),
      );
    } else if (!_inLatin && english != null) {
      _loaded = key;
      _reader.load(
        english.linePieces(lines),
        EnglishPieceVoice(
          _speech,
          english.locale,
          english.voice(_s.englishPrayerVoice),
          english.voice(_s.englishResponseVoice),
        ),
      );
    }
    setState(() {});
  }

  Future<void> _play() async {
    final english = _english;
    if (!_inLatin &&
        english != null &&
        !await _speech.hasVoice(english.voice(_s.englishPrayerVoice).name)) {
      // Never another voice in its place: the user gets the missing one (R7.10).
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'The English voice needs Google’s US English voice data.',
          ),
          action: SnackBarAction(
            label: 'Get it',
            onPressed: _speech.openSettings,
          ),
        ),
      );
      return;
    }
    if (mounted) setState(() => _problem = null);
    await _reader.play();
    final e = _reader.error;
    if (e != null) _fail('The voice could not finish: $e');
  }

  String _name(bool response) {
    if (_inLatin) {
      final v = _latin?.voices;
      if (v == null) return '…';
      return response
          ? v.byId(_s.latinResponseVoice, fallback: defaultResponseVoice).name
          : v.byId(_s.latinPrayerVoice).name;
    }
    final e = _english;
    if (e == null) return '…';
    return e
        .voice(response ? _s.englishResponseVoice : _s.englishPrayerVoice)
        .label;
  }

  Future<void> _pickVoice(bool response) async {
    await _reader.stop();
    if (!mounted) return;
    final latin = _latin, english = _english;
    final role = !_s.twoVoices
        ? 'Voice'
        : response
        ? 'Response voice'
        : 'Prayer voice';
    if (_inLatin && latin != null) {
      await showVoiceList(
        context,
        title: '$role (Latin)',
        voices: [
          for (final v in latin.voices.voices)
            VoiceChoice(v.id, v.name, v.kind),
        ],
        selected: response ? _s.latinResponseVoice : _s.latinPrayerVoice,
        onPick: (id) => _s.update(
          (x) => response ? x.latinResponseVoice = id : x.latinPrayerVoice = id,
        ),
        onSample: (id) async {
          await latin.stop();
          await latin.say(latinSample, latin.voices.byId(id), _s.tuningOf(id));
        },
        tuning: _s.tuningOf,
        onTune: (id, t) => _s.update((x) => x.voiceTuning[id] = t),
      );
      await latin.stop();
    } else if (english != null) {
      await showVoiceList(
        context,
        title: '$role (English)',
        voices: [
          for (final v in english.voices)
            VoiceChoice(v.id, v.label, 'Phone voice'),
        ],
        selected: response ? _s.englishResponseVoice : _s.englishPrayerVoice,
        onPick: (id) => _s.update(
          (x) => response
              ? x.englishResponseVoice = id
              : x.englishPrayerVoice = id,
        ),
        onSample: (id) async {
          await _speech.stop();
          await _speech.say(
            english.respell(englishSample),
            english.locale,
            voice: english.voice(id).name,
          );
        },
      );
      await _speech.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controls = PrayerReadingControls(
      hasLatin: _hasLatin,
      latin: _inLatin,
      twoVoices: _s.twoVoices,
      prayerVoice: _name(false),
      responseVoice: _name(true),
      onLatin: (v) => _s.update((x) => x.readInLatin = v),
      onTwoVoices: (v) => _s.update((x) => x.twoVoices = v),
      onPrayerVoice: () => _pickVoice(false),
      onResponseVoice: () => _pickVoice(true),
      problem: _problem,
    );
    return Stack(
      children: [
        widget.builder(context, controls),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12 + MediaQuery.viewPaddingOf(context).bottom,
          child: PrayerDeck(reader: _reader, onPlay: () => unawaited(_play())),
        ),
      ],
    );
  }
}
