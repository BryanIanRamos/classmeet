import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/device/speech_engine.dart';
import '../../../data/local/device_prefs.dart';
import '../../../data/models/reader.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/reader_repository.dart';

/// What the reader's Listen mode (89) shows: the transcript while it loads,
/// then where the playback is.
final class ListenState {
  const ListenState({
    this.transcript = const AsyncLoading(),
    this.position = Duration.zero,
    this.playing = false,
    this.speed = PlaybackSpeed.x1,
  });

  /// The transcript: loading, loaded, or failed to load.
  final AsyncValue<Transcript> transcript;

  /// How far into the audio the playback is, from zero to [total].
  final Duration position;

  /// The audio is playing. It is paused otherwise, also at the end.
  final bool playing;

  /// How fast the audio plays: 1x until the student picks another speed,
  /// then the last one picked (remembered on the device, D-22).
  final PlaybackSpeed speed;

  /// The sentences of the loaded transcript, in playing order.
  List<TranscriptSentence> get sentences =>
      transcript.value?.sentences ?? const [];

  /// Length of the audio; zero until the transcript is loaded.
  Duration get total => transcript.value?.total ?? Duration.zero;

  /// Share of the audio played, 0 to 1.
  double get fraction => total <= Duration.zero
      ? 0
      : (position.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0);

  /// The audio has played to its end.
  bool get atEnd => total > Duration.zero && position >= total;

  /// The sentence being read: the last one that started at or before
  /// [position] (the first one before any has), or null without sentences.
  /// After the last sentence ended it stays the last one.
  int? get currentIndex {
    final all = sentences;
    if (all.isEmpty) return null;
    var current = 0;
    for (var i = 1; i < all.length; i++) {
      if (all[i].start > position) break;
      current = i;
    }
    return current;
  }

  ListenState copyWith({
    AsyncValue<Transcript>? transcript,
    Duration? position,
    bool? playing,
    PlaybackSpeed? speed,
  }) => ListenState(
    transcript: transcript ?? this.transcript,
    position: position ?? this.position,
    playing: playing ?? this.playing,
    speed: speed ?? this.speed,
  );
}

/// Loads the transcript of a material and plays it for the Listen mode (89).
///
/// While [ListenState.playing], a [Timer] ticks every [tick] and moves the
/// position on by one tick times the speed's factor, so 0.75x moves it
/// 187.5 ms per tick: the transcript's own timing. The position stops at the
/// end of the audio, paused; play from the end starts again from zero.
///
/// With a voice ([SpeechEngine.speaks], the phone's text to speech, 10.5)
/// the sentences are said one by one at the speed's rate, and the voice
/// leads: the position waits just before the next sentence until the voice
/// has finished this one, and jumps to the next sentence when the voice is
/// done first. Pause, seek and skip cut the voice short; playing again says
/// the sentence under the position from its start. A new speed is heard
/// from the next sentence. If the voice fails, the error is reported and
/// the timer plays on alone. A silent engine (tests, desktop) leaves the
/// timer alone. All of this is the "engine" section at the end of the
/// class.
///
/// The provider is auto-disposed, so leaving the mode or the reader stops the
/// playback (the timer is cancelled with it). Answers that come back after
/// that, or after a newer load, are dropped (`ref.mounted`).
class ListenController extends Notifier<ListenState> {
  ListenController(this.materialId);

  final String materialId;

  /// Time between two ticks of the timer.
  static const tick = Duration(milliseconds: 250);

  /// Skipping back from further into a sentence than this restarts the
  /// sentence; from nearer its start it goes to the sentence before.
  static const restartAfter = Duration(seconds: 2);

  /// Counts the loads, so an answer to an older one is ignored.
  int _loads = 0;

  @override
  ListenState build() {
    // Kept here: `ref` is off limits once the provider is disposed, and
    // disposing stops the voice.
    _engine = ref.read(speechEngineProvider);
    ref.onDispose(_stop);
    unawaited(_load(ref.watch(readerRepositoryProvider)));
    final saved = ref.read(devicePrefsProvider).getString(PrefKeys.listenSpeed);
    return ListenState(
      speed: PlaybackSpeed.values.asNameMap()[saved] ?? PlaybackSpeed.x1,
    );
  }

  Future<void> _load(ReaderRepository repository) async {
    final load = ++_loads;
    try {
      final transcript = await repository.fetchTranscript(materialId);
      if (!ref.mounted || load != _loads) return;
      state = state.copyWith(transcript: AsyncData(transcript));
    } on Object catch (error, stackTrace) {
      if (!ref.mounted || load != _loads) return;
      state = state.copyWith(transcript: AsyncError(error, stackTrace));
    }
  }

  /// Loads the transcript again, from the start of the audio (the error
  /// state's "Try again"). The speed stays.
  void reload() {
    _stop();
    state = ListenState(speed: state.speed);
    unawaited(_load(ref.read(readerRepositoryProvider)));
  }

  /// Plays from the current position, or from zero at the end of the audio.
  /// Does nothing before a transcript with sound is loaded.
  void play() {
    if (state.total <= Duration.zero) return;
    state = state.copyWith(
      position: state.atEnd ? Duration.zero : state.position,
      playing: true,
    );
    _start();
  }

  void pause() {
    if (!state.playing) return;
    _stop();
    state = state.copyWith(playing: false);
  }

  /// Plays when paused, pauses when playing.
  void togglePlaying() => state.playing ? pause() : play();

  /// Plays at [speed] from now on. The position stays where it is. The
  /// speed is remembered on this device for the next Listen (D-22).
  void setSpeed(PlaybackSpeed speed) {
    if (speed == state.speed) return;
    state = state.copyWith(speed: speed);
    final prefs = ref.read(devicePrefsProvider);
    unawaited(
      writeOrReport(
        () => prefs.setString(PrefKeys.listenSpeed, speed.name),
        what: 'the listen speed',
      ),
    );
  }

  /// Moves to [to], held between zero and the end of the audio. Playing goes
  /// on from there, unless that is the end.
  void seek(Duration to) {
    _moveTo(to < Duration.zero ? Duration.zero : to);
    if (state.playing && _voiced) {
      _silence();
      _say(state.currentIndex);
    }
  }

  /// To the start of the sentence being read when more than [restartAfter]
  /// into it, otherwise to the start of the sentence before it.
  void skipBack() {
    final index = state.currentIndex;
    if (index == null) return;
    final sentences = state.sentences;
    final current = sentences[index];
    final restart = index == 0 || state.position - current.start > restartAfter;
    seek(restart ? current.start : sentences[index - 1].start);
  }

  /// To the start of the next sentence; from the last one to the end of the
  /// audio, paused.
  void skipForward() {
    final index = state.currentIndex;
    if (index == null) return;
    final sentences = state.sentences;
    seek(
      index + 1 < sentences.length ? sentences[index + 1].start : state.total,
    );
  }

  /// Sets the position, held to the end of the audio; reaching the end stops
  /// the playback.
  void _moveTo(Duration position) {
    final total = state.total;
    final held = position > total ? total : position;
    final ended = state.playing && held >= total;
    if (ended) _stop();
    state = state.copyWith(position: held, playing: ended ? false : null);
  }

  // The engine: the part that knows time passes (see the class comment).

  Timer? _timer;
  late SpeechEngine _engine;

  /// Counts what the voice was asked to say, so the end of an older
  /// sentence (cut short, or from before a seek) is ignored.
  int _utterance = 0;

  /// The sentence the voice is saying, or null.
  int? _saying;

  /// The voice failed once; the timer plays alone from then on.
  bool _voiceFailed = false;

  /// How far before the next sentence the position waits for the voice, so
  /// the highlight stays on the sentence being said.
  static const _holdGap = Duration(milliseconds: 1);

  bool get _voiced => _engine.speaks && !_voiceFailed;

  void _start() {
    _timer ??= Timer.periodic(tick, (_) => _onTick());
    if (_voiced && _saying == null) _say(state.currentIndex);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _silence();
  }

  /// Cuts the voice short.
  void _silence() {
    _utterance++;
    if (_saying == null) return;
    _saying = null;
    unawaited(_quietly(_engine.stop));
  }

  void _say(int? index) {
    if (index == null) return;
    final utterance = ++_utterance;
    _saying = index;
    unawaited(_sayThenGoOn(index, utterance));
  }

  Future<void> _sayThenGoOn(int index, int utterance) async {
    try {
      await _engine.speak(
        state.sentences[index].text,
        rate: state.speed.factor,
      );
    } on Object catch (error, stack) {
      if (!ref.mounted || utterance != _utterance) return;
      _saying = null;
      _voiceFailed = true;
      _report(error, stack, 'while reading the transcript aloud');
      return;
    }
    if (!ref.mounted || utterance != _utterance) return;
    _saying = null;
    final sentences = state.sentences;
    final next = index + 1;
    if (next >= sentences.length) {
      _moveTo(state.total);
      return;
    }
    // The voice was quicker than the transcript's timing.
    if (state.position < sentences[next].start) _moveTo(sentences[next].start);
    if (state.playing) _say(next);
  }

  void _onTick() {
    final step = Duration(
      microseconds: (tick.inMicroseconds * state.speed.factor).round(),
    );
    var to = state.position + step;
    if (_saying case final saying?) {
      final hold = _holdFor(saying);
      if (to > hold) to = hold < state.position ? state.position : hold;
    }
    _moveTo(to);
  }

  /// As far as the position goes while the voice is still saying sentence
  /// [index]: just before the next sentence (or the end of the audio), and
  /// never before [index]'s own start.
  Duration _holdFor(int index) {
    final sentences = state.sentences;
    final next = index + 1 < sentences.length
        ? sentences[index + 1].start
        : state.total;
    final hold = next - _holdGap;
    final start = sentences[index].start;
    return hold < start ? start : hold;
  }

  /// Runs an engine call whose failure only matters to the log.
  Future<void> _quietly(Future<void> Function() call) async {
    try {
      await call();
    } on Object catch (error, stack) {
      _report(error, stack, 'while stopping the voice');
    }
  }

  static void _report(Object error, StackTrace stack, String context) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'classmeet',
        context: ErrorDescription(context),
      ),
    );
  }
}

final listenControllerProvider = NotifierProvider.autoDispose
    .family<ListenController, ListenState, String>(ListenController.new);
