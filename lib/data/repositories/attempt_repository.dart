import '../models/attempt.dart';
import '../models/quiz.dart';

/// Playing a quiz: start, answer, finish (124–126, 129, 132).
abstract interface class AttemptRepository {
  /// Starts a run of [quizId]; [kind] says whether it is a game (with
  /// [mode] and hearts), a generated quiz or an assigned quiz. A Standard
  /// game can ask in one question type ([format], D-37), which may leave
  /// questions out: [total] is then how many it asks (the quiz's count when
  /// null).
  Future<Attempt> startAttempt({
    required String quizId,
    required GameMode mode,
    required GameSettings settings,
    AttemptKind kind = AttemptKind.game,
    QuizFormat? format,
    int? total,
  });

  /// Starts mistake practice (QS4): an [AttemptKind.mistakePractice] run on
  /// a snapshot of the Mistake Bank's questions still to master, of
  /// [classCode] (null: every class). Its quiz is the practice set, served
  /// like any quiz but not listed among the user's quizzes; each question's
  /// category says how often it was missed ("ITE13 · Missed 3 times"). Null
  /// when no due question can be practised.
  Future<Attempt?> startMistakePractice({String? classCode});

  /// Starts "Quiz me" on [text], a sentence of the reviewer [materialId]
  /// (RQ1): an [AttemptKind.readerQuiz] run on one question about it, whose
  /// category is the reviewer's week ("Week 1 · Computer Basics"). Its quiz,
  /// "Quick practice", is served like any quiz but not listed among the
  /// user's quizzes. Null when there is no question to ask on it yet.
  Future<Attempt?> startReaderQuiz({
    required String materialId,
    required String text,
  });

  Future<Attempt> fetchAttempt(String attemptId);

  /// Records an answer (also a retry or a reveal) and returns the attempt.
  /// In a game, a generated quiz or a reader quiz a wrong or revealed answer
  /// files a miss in the Mistake Bank (an assigned quiz files none: its
  /// answers stay hidden); in mistake practice the first answer to a question
  /// counts towards mastering it (right: one more in a row; wrong: a miss).
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer);

  /// Ends the attempt, scores it and books its points and XP.
  Future<Attempt> finishAttempt(String attemptId);

  /// The attempt before [attemptId] on the same quiz, for the comparison
  /// bars on the results screen (132).
  Future<Attempt?> fetchPreviousAttempt(String attemptId);
}
