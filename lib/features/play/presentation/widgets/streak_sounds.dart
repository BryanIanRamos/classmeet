import '../../../../core/assets/app_sounds.dart';
import '../../application/game_sounds.dart';
import '../../application/streak_race_controller.dart';
import '../../application/streak_run_controller.dart';

/// What Streak Run and its race sound like. A right answer rings higher
/// for each step of the combo, up to [StreakRunRules.comboCap].
abstract final class StreakSounds {
  static const _combo = [
    AppSound.correct,
    AppSound.streak2,
    AppSound.streak3,
    AppSound.streak4,
    AppSound.streak5,
  ];

  static const all = [
    ..._combo,
    AppSound.wrong,
    AppSound.streakLost,
    AppSound.tick,
    AppSound.timeUp,
    AppSound.powerUp,
    AppSound.victory,
    AppSound.defeat,
  ];

  /// The sound of a right answer that makes the combo [combo].
  static AppSound rightAt(int combo) =>
      _combo[(combo - 1).clamp(0, _combo.length - 1)];

  static AppSound _missAt(int comboBefore, {required bool timedOut}) => timedOut
      ? AppSound.timeUp
      : comboBefore >= 2
      ? AppSound.streakLost
      : AppSound.wrong;

  static List<GameSoundCue> runCues(
    StreakRunState? before,
    StreakRunState? after,
  ) {
    if (before == null || after == null || after.questions.isEmpty) {
      return const [];
    }
    if (after.finished) {
      if (before.finished) return const [];
      // Out of lives is a loss, unless the run set a new best.
      final won = !after.outOfLives || after.score > after.previousBest;
      return [cueNow(won ? AppSound.victory : AppSound.defeat)];
    }
    if (after.used.length > before.used.length) {
      return [cueNow(AppSound.powerUp)];
    }
    if (after.answered && !(before.answered && before.index == after.index)) {
      return [
        cueNow(
          after.combo > 0
              ? rightAt(after.combo)
              : _missAt(before.combo, timedOut: after.timedOut),
        ),
      ];
    }
    return tickCue(before.secondsLeft, after.secondsLeft);
  }

  static List<GameSoundCue> raceCues(
    StreakRaceState? before,
    StreakRaceState? after,
  ) {
    if (before == null || after == null || after.questions.isEmpty) {
      return const [];
    }
    if (after.finished) {
      if (before.finished) return const [];
      return [
        cueNow(
          after.placeOf(after.me) == 1 ? AppSound.victory : AppSound.defeat,
        ),
      ];
    }
    final mark = after.myMark;
    if (mark != before.myMark || after.index != before.index) {
      return switch (mark) {
        RaceMark.right => [cueNow(rightAt(after.me.combo))],
        RaceMark.wrong || RaceMark.timedOut => [
          cueNow(_missAt(before.me.combo, timedOut: mark == RaceMark.timedOut)),
        ],
        RaceMark.pending || null => const [],
      };
    }
    // Once answered, the rest of the clock is the others'.
    if (mark != RaceMark.pending) return const [];
    return tickCue(before.secondsLeft, after.secondsLeft);
  }
}
