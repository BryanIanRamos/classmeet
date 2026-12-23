import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../play/application/play_providers.dart';

/// What "Review questions" (PP5) shows: the new quiz and its questions.
typedef QuizReviewView = ({Quiz quiz, List<Question> questions});

/// The generated quiz [quizId] and its questions, loaded together.
final quizReviewProvider = FutureProvider.autoDispose
    .family<QuizReviewView, String>((ref, quizId) async {
      final quizzes = ref.watch(quizRepositoryProvider);
      final (quiz, questions) = await (
        quizzes.fetchQuiz(quizId),
        quizzes.fetchQuestions(quizId),
      ).wait;
      return (quiz: quiz, questions: questions);
    });

/// Where "Regenerate" on PP5 stands: dropping the quiz, or failed (the page
/// says so and the button works again).
final class QuizReviewState {
  const QuizReviewState({this.discarding = false, this.failed = false});

  final bool discarding;
  final bool failed;
}

/// "Regenerate" on PP5 for one quiz: [discard] drops it from the user's
/// quizzes (the list reloads) and says whether it went, so the page can go
/// back to step 2 (115) for another. The provider stays alive until it is
/// done.
class QuizReviewController extends Notifier<QuizReviewState> {
  QuizReviewController(this.quizId);

  final String quizId;

  @override
  QuizReviewState build() => const QuizReviewState();

  Future<bool> discard() async {
    if (state.discarding) return false;
    final keepAlive = ref.keepAlive();
    state = const QuizReviewState(discarding: true);
    try {
      await ref.read(createRepositoryProvider).discardQuiz(quizId);
      if (!ref.mounted) return false;
      ref.invalidate(myQuizzesProvider);
      state = const QuizReviewState();
      return true;
    } on Object {
      if (ref.mounted) state = const QuizReviewState(failed: true);
      return false;
    } finally {
      keepAlive.close();
    }
  }
}

final quizReviewControllerProvider = NotifierProvider.autoDispose
    .family<QuizReviewController, QuizReviewState, String>(
      QuizReviewController.new,
    );
