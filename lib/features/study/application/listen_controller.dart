import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
/// Playback is faked until task 10.5 brings text to speech (`flutter_tts`):
/// while [ListenState.playing], a [Timer] ticks every [tick] and moves the
/// position on by one tick times the speed's factor, so 0.75x moves it
/// 187.5 ms per tick. The position stops at the end of the audio, paused; play
/// from the end starts again from zero. Everything that touches the timer is
/// in the "engine" section at the end of this class (`_start`, `_stop`,
/// `_onTick`); the speech engine replaces only that part.
///
/// The provider is auto-disposed, so leaving the mode or the reader stops the
/// playback (the timer is cancelled with it). Answers that come back after
/// that, or after a newer load, are dropped (`ref.mounted`).
class ListenController extends Notifier<ListenState> {
  ListenController(this.materialId);

  final String materialId;

  /// Time between two ticks of the fake engine.
  static const tick = Duration(milliseconds: 250);

  /// Skipping back from further into a sentence than this restarts the
  /// sentence; from nearer its start it goes to the sentence before.
  static const restartAfter = Duration(seconds: 2);

  Timer? _timer;

  /// Counts the loads, so an answer to an older one is ignored.
  int _loads = 0;

  @override
  ListenState build() {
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

  // The engine: the one part that knows time passes. Text to speech (10.5)
  // takes over these three and reports its progress through [_moveTo].

  void _start() => _timer ??= Timer.periodic(tick, (_) => _onTick());

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _onTick() {
    final step = Duration(
      microseconds: (tick.inMicroseconds * state.speed.factor).round(),
    );
    _moveTo(state.position + step);
  }
}

final listenControllerProvider = NotifierProvider.autoDispose
    .family<ListenController, ListenState, String>(ListenController.new);
