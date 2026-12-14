import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/device_prefs.dart';
import '../../../data/models/attempt.dart';
import '../../../data/models/quiz.dart';
import '../../../data/models/rush_room.dart';
import '../../../data/providers.dart';
import 'semester_rush_controller.dart';
import 'semester_rush_rules.dart';

/// The choices on the quiz setup (123) and where starting stands.
final class QuizSetupState {
  const QuizSetupState({
    this.mode = GameMode.standard,
    this.settings = const GameSettings(),
    this.starting = false,
    this.failed = false,
    this.rushLength = RushLength.quick,
    this.rushOnline = true,
    this.rushClassmates = 3,
    this.rushLevel = RushLevel.sophomore,
  });

  final GameMode mode;
  final GameSettings settings;

  /// Semester Rush (D-34): the match length; whether friends play online
  /// in a room (D-36) or computer classmates in practice; and for practice,
  /// how many play (1 to 5) and how well they answer.
  final RushLength rushLength;
  final bool rushOnline;
  final int rushClassmates;
  final RushLevel rushLevel;

  /// The Semester Rush match these choices set up for [quizId].
  RushSetup rushSetup(String quizId) => RushSetup(
    quizId: quizId,
    length: rushLength,
    classmates: List.filled(rushClassmates, rushLevel),
  );

  /// The run is being started: the button waits.
  final bool starting;

  /// Starting failed; the button tries again.
  final bool failed;

  QuizSetupState copyWith({
    GameMode? mode,
    GameSettings? settings,
    bool? starting,
    bool? failed,
    RushLength? rushLength,
    bool? rushOnline,
    int? rushClassmates,
    RushLevel? rushLevel,
  }) => QuizSetupState(
    mode: mode ?? this.mode,
    settings: settings ?? this.settings,
    starting: starting ?? this.starting,
    failed: failed ?? this.failed,
    rushLength: rushLength ?? this.rushLength,
    rushOnline: rushOnline ?? this.rushOnline,
    rushClassmates: rushClassmates ?? this.rushClassmates,
    rushLevel: rushLevel ?? this.rushLevel,
  );
}

/// Which quiz is set up, and the game mode it opens with (a mode card on the
/// hub, 122).
typedef QuizSetupArgs = ({String quizId, GameMode mode});

/// Drives the quiz setup (123): the game mode, the settings and starting the
/// run. One start runs at a time; a late answer after the screen closed is
/// dropped.
///
/// The game settings are remembered on this device (D-22): the setup opens
/// with the last ones chosen, and each toggle is saved as it changes. The
/// mode comes from the card that opened the setup.
class QuizSetupController extends Notifier<QuizSetupState> {
  QuizSetupController(this.args);

  final QuizSetupArgs args;

  @override
  QuizSetupState build() {
    final prefs = ref.read(devicePrefsProvider);
    const defaults = GameSettings();
    return QuizSetupState(
      mode: args.mode,
      settings: GameSettings(
        askBeforeReveal:
            prefs.getBool(PrefKeys.gameAskBeforeReveal) ??
            defaults.askBeforeReveal,
        showComments:
            prefs.getBool(PrefKeys.gameShowComments) ?? defaults.showComments,
        timed: prefs.getBool(PrefKeys.gameTimed) ?? defaults.timed,
      ),
    );
  }

  void selectMode(GameMode mode) => state = state.copyWith(mode: mode);

  void setAskBeforeReveal(bool on) {
    state = state.copyWith(
      settings: state.settings.copyWith(askBeforeReveal: on),
    );
    _save(PrefKeys.gameAskBeforeReveal, on);
  }

  void setShowComments(bool on) {
    state = state.copyWith(settings: state.settings.copyWith(showComments: on));
    _save(PrefKeys.gameShowComments, on);
  }

  /// Kept with the run; the timer is not designed (GAP-17).
  void setTimed(bool on) {
    state = state.copyWith(settings: state.settings.copyWith(timed: on));
    _save(PrefKeys.gameTimed, on);
  }

  void setRushLength(RushLength length) =>
      state = state.copyWith(rushLength: length);

  /// Friends online in a room, or computer classmates (practice).
  void setRushOnline(bool online) =>
      state = state.copyWith(rushOnline: online, failed: false);

  /// How many computer classmates play: 1 to 5, so 2 to 6 players.
  void setRushClassmates(int count) => state = state.copyWith(
    rushClassmates: count.clamp(
      RushRules.minPlayers - 1,
      RushRules.maxPlayers - 1,
    ),
  );

  void setRushLevel(RushLevel level) =>
      state = state.copyWith(rushLevel: level);

  void _save(String key, bool on) {
    final prefs = ref.read(devicePrefsProvider);
    unawaited(
      writeOrReport(() => prefs.setBool(key, on), what: 'the game settings'),
    );
  }

  /// "Create room" (Semester Rush online, D-36): a room on the quiz titled
  /// [quizTitle], with the student as host; null when it failed
  /// ([QuizSetupState.failed]) or one is being made already.
  Future<RushRoom?> createRoom(String quizTitle) async {
    final setup = state;
    if (setup.starting) return null;
    state = setup.copyWith(starting: true, failed: false);
    try {
      final room = await ref
          .read(rushRoomRepositoryProvider)
          .createRoom(
            quizId: args.quizId,
            quizTitle: quizTitle,
            length: setup.rushLength,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(starting: false);
      return room;
    } on Object {
      if (ref.mounted) state = state.copyWith(starting: false, failed: true);
      return null;
    }
  }

  /// "Start playing": the new attempt, or null when it failed
  /// ([QuizSetupState.failed]), one is starting already, or the mode has no
  /// run yet (Quiz Battle, GAP-15).
  Future<Attempt?> start() async {
    final setup = state;
    if (setup.starting || !setup.mode.isDesigned) return null;
    state = setup.copyWith(starting: true, failed: false);
    try {
      final attempt = await ref
          .read(attemptRepositoryProvider)
          .startAttempt(
            quizId: args.quizId,
            mode: setup.mode,
            settings: setup.settings,
          );
      if (!ref.mounted) return null;
      state = state.copyWith(starting: false);
      return attempt;
    } on Object {
      if (ref.mounted) state = state.copyWith(starting: false, failed: true);
      return null;
    }
  }
}

final quizSetupControllerProvider = NotifierProvider.autoDispose
    .family<QuizSetupController, QuizSetupState, QuizSetupArgs>(
      QuizSetupController.new,
    );
