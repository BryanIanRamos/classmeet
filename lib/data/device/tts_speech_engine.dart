import 'package:flutter_tts/flutter_tts.dart';

import 'speech_engine.dart';

/// [SpeechEngine] on the phone's text to speech (flutter_tts, task 10.5).
///
/// Only `main` creates it, on Android and iOS. Each [speak] waits for the
/// end of its text (`awaitSpeakCompletion`). flutter_tts takes rates from 0
/// to 1 with the voice's normal pace at 0.5, so a rate factor maps to half
/// of it ([platformRate]: 1.5x is 0.75). On Android the plugin doubles it
/// for `TextToSpeech.setSpeechRate`, where 1 is normal (flutter_tts 4.2.5,
/// `FlutterTtsPlugin.kt`). The device's own voice and language are used.
final class TtsSpeechEngine implements SpeechEngine {
  TtsSpeechEngine([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  /// Set once, before the first sentence.
  Future<void>? _setUp;

  /// flutter_tts's rate for a pace factor, held to its 0–1 range.
  static double platformRate(double rate) => (rate * 0.5).clamp(0.0, 1.0);

  @override
  bool get speaks => true;

  @override
  Future<void> speak(String text, {required double rate}) async {
    await (_setUp ??= _tts.awaitSpeakCompletion(true));
    await _tts.setSpeechRate(platformRate(rate));
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}
