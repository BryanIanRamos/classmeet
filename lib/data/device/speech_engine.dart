/// Reads text aloud for Listen (89, task 10.5).
///
/// On the phone this is the platform's text to speech (`TtsSpeechEngine`,
/// chosen in `main`). Everywhere else (tests, renders, desktop builds) the
/// app uses [SilentSpeechEngine], and Listen plays the transcript's own
/// timing without sound.
abstract interface class SpeechEngine {
  /// False for an engine that makes no sound: Listen then times the
  /// sentences itself instead of waiting for the voice.
  bool get speaks;

  /// Says [text] at [rate] (1 is the normal pace, 1.5 half as fast again)
  /// and completes when the text has been said. After [stop] it may
  /// complete early, late or never, so callers stop waiting on it then.
  Future<void> speak(String text, {required double rate});

  /// Cuts the speech short.
  Future<void> stop();
}

/// Says nothing and completes at once ([speaks] is false).
final class SilentSpeechEngine implements SpeechEngine {
  const SilentSpeechEngine();

  @override
  bool get speaks => false;

  @override
  Future<void> speak(String text, {required double rate}) async {}

  @override
  Future<void> stop() async {}
}
