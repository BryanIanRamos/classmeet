import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/attempt.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';

/// The choices on the quiz setup (123) and where starting stands.
final class QuizSetupState {
  const QuizSetupState({
    this.mode = GameMode.standard,
    this.settings = const GameSettings(),
    this.starting = false,
    this.failed = false,
  });

  final GameMode mode;
  final GameSettings settings;

  /// The run is being started: the button waits.
  final bool starting;

  /// Starting failed; the button tries again.
  final bool failed;

  QuizSetupState copyWith({
    GameMode? mode,
    GameSettings? settings,
    bool? starting,
    bool? failed,
  }) => QuizSetupState(
    mode: mode ?? this.mode,
    settings: settings ?? this.settings,
    starting: starting ?? this.starting,
    failed: failed ?? this.failed,
  );
}

/// Which quiz is set up, and the game mode it opens with (a mode card on the
/// hub, 122).
typedef QuizSetupArgs = ({String quizId, GameMode mode});

/// Drives the quiz setup (123): the game mode, the settings and starting the
/// run. One start runs at a time; a late answer after the screen closed is
/// dropped.
class QuizSetupController extends Notifier<QuizSetupState> {
  QuizSetupController(this.args);

  final QuizSetupArgs args;

  @override
  QuizSetupState build() => QuizSetupState(mode: args.mode);

  void selectMode(GameMode mode) => state = state.copyWith(mode: mode);

  void setAskBeforeReveal(bool on) => state = state.copyWith(
    settings: state.settings.copyWith(askBeforeReveal: on),
  );

  void setShowComments(bool on) => state = state.copyWith(
    settings: state.settings.copyWith(showComments: on),
  );

  /// Kept with the run; the timer is not designed (GAP-17).
  void setTimed(bool on) =>
      state = state.copyWith(settings: state.settings.copyWith(timed: on));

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
