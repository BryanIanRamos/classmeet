import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/attempt.dart';
import '../../../data/models/comment.dart';
import '../../../data/models/login_reward.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import 'quiz_formats.dart';

/// The class discussion of a question (126, and the discussion sheet, 128),
/// newest as the repository lists them. Alive only while a page shows it.
final questionCommentsProvider = FutureProvider.autoDispose
    .family<List<Comment>, String>(
      (ref, questionId) =>
          ref.watch(commentRepositoryProvider).fetchComments(questionId),
    );

/// "My quizzes" on the Play hub (122), newest first.
final myQuizzesProvider = FutureProvider<List<Quiz>>(
  (ref) => ref.watch(quizRepositoryProvider).fetchQuizzes(),
);

/// The quiz the Play hub banner offers to continue (122), if any.
final continueQuizProvider = FutureProvider<Quiz?>(
  (ref) => ref.watch(quizRepositoryProvider).fetchContinueQuiz(),
);

/// "Daily login rewards" (122).
final loginRewardsProvider = FutureProvider<LoginRewardWeek>(
  (ref) => ref.watch(questRepositoryProvider).fetchLoginRewards(),
);

/// One quiz (123). An unknown id fails.
final quizProvider = FutureProvider.autoDispose.family<Quiz, String>(
  (ref, quizId) => ref.watch(quizRepositoryProvider).fetchQuiz(quizId),
);

/// How many questions of a quiz each question type of a Standard game can
/// ask (D-37): the counts on the setup's chips and the Play hub's sheet.
final quizFormatCountsProvider = FutureProvider.autoDispose
    .family<Map<QuizFormat, int>, String>((ref, quizId) async {
      final questions = await ref
          .watch(quizRepositoryProvider)
          .fetchQuestions(quizId);
      return {
        for (final format in QuizFormat.values)
          format: QuizFormats.countOf(questions, format),
      };
    });

/// A finished attempt, the one before it on the same quiz (132), the quiz's
/// questions (the ones reviewed in mistake practice, CP12) and where they
/// come from ("Week 2 · Number Systems", GQ28; null when none says).
typedef AttemptReport = ({
  Attempt attempt,
  Attempt? previous,
  Quiz quiz,
  List<Question> questions,
  String? source,
});

final attemptReportProvider = FutureProvider.autoDispose
    .family<AttemptReport, String>((ref, attemptId) async {
      final attempts = ref.watch(attemptRepositoryProvider);
      final quizzes = ref.watch(quizRepositoryProvider);
      final (attempt, previous) = await (
        attempts.fetchAttempt(attemptId),
        attempts.fetchPreviousAttempt(attemptId),
      ).wait;
      final (quiz, questions) = await (
        quizzes.fetchQuiz(attempt.quizId),
        quizzes.fetchQuestions(attempt.quizId),
      ).wait;
      final source = questions
          .map((q) => q.sourceLabel)
          .firstWhere(
            (s) => s != null && s.trim().isNotEmpty,
            orElse: () => null,
          );
      return (
        attempt: attempt,
        previous: previous,
        quiz: quiz,
        questions: questions,
        source: source,
      );
    });
