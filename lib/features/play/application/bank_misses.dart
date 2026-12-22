import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import 'mistake_bank_controller.dart';

/// Puts the questions [missed] in a game of [quizId] into the Mistake Bank
/// (127), as a quiz's wrong answers are (D-46), then refreshes the bank.
/// Each question counts once per game. A failure is quiet: the game's
/// results do not depend on it, and the next miss tries again.
Future<void> bankMisses(
  Ref ref,
  String quizId,
  Iterable<Question> missed,
) async {
  final questions = {for (final q in missed) q.id: q}.values.toList();
  if (questions.isEmpty) return;
  try {
    final quiz = await ref.read(quizRepositoryProvider).fetchQuiz(quizId);
    await ref
        .read(mistakeRepositoryProvider)
        .recordMisses(classCode: quiz.classCode, questions: questions);
    if (ref.mounted) ref.invalidate(mistakeBankControllerProvider);
  } on RepositoryException {
    // Quiet (see above).
  }
}
