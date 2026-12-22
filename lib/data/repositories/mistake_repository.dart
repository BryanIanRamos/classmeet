import '../models/mistake.dart';
import '../models/quiz.dart';

/// The mistake bank (127): missed questions until they are mastered.
abstract interface class MistakeRepository {
  /// [classCode] null means All.
  Future<List<MistakeEntry>> fetchMistakes({String? classCode});

  Future<MistakeBankSummary> fetchSummary();

  /// One missed question and its answer; throws when the bank has no
  /// [questionId].
  Future<MistakeDetail> fetchMistake(String questionId);

  /// Records a practice answer and returns the updated entry.
  Future<MistakeEntry> recordPractice(
    String questionId, {
    required bool correct,
  });

  /// Banks [questions] missed in a game of [classCode]'s quiz (D-46), as a
  /// quiz's wrong answers are: a new entry each, or one more miss (and the
  /// streak back to 0) for one already in the bank.
  Future<void> recordMisses({
    required String classCode,
    required List<Question> questions,
  });
}
