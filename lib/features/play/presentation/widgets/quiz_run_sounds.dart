import '../../../../core/assets/app_sounds.dart';
import '../../application/game_sounds.dart';
import '../../application/quiz_run_controller.dart';

/// What a quiz sounds like (games, generated quizzes, practice). An
/// assigned quiz shows no feedback, so it sounds the same right or wrong.
abstract final class QuizRunSounds {
  static const all = [
    AppSound.tap,
    AppSound.correct,
    AppSound.wrong,
    AppSound.victory,
    AppSound.defeat,
  ];

  static List<GameSoundCue> cuesOf(QuizRun? before, QuizRun? after) {
    if (before == null || after == null || !after.hasQuestions) return const [];
    if (after.finished != null) {
      if (before.finished != null) return const [];
      // Out of hearts was heard already; a submitted quiz has no grade yet.
      if (before.phase == QuizRunPhase.outOfHearts) return const [];
      return [
        cueNow(after.kind.revealsAnswers ? AppSound.victory : AppSound.tap),
      ];
    }
    if (after.phase != before.phase) {
      return switch (after.phase) {
        QuizRunPhase.correct => [cueNow(AppSound.correct)],
        QuizRunPhase.wrong => [cueNow(AppSound.wrong)],
        // Asked for after a wrong answer, or shown right after it.
        QuizRunPhase.revealed => [
          cueNow(
            before.phase == QuizRunPhase.wrong ? AppSound.tap : AppSound.wrong,
          ),
        ],
        QuizRunPhase.outOfHearts => [cueNow(AppSound.defeat)],
        QuizRunPhase.answering || QuizRunPhase.review => const [],
      };
    }
    final picked =
        after.index == before.index &&
        after.selected != null &&
        after.selected != before.selected;
    // A pick that is checked at once is heard as right or wrong.
    final told = after.checksOnTap && after.kind.revealsAnswers;
    return picked && !told ? [cueNow(AppSound.tap)] : const [];
  }
}
