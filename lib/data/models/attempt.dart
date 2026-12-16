import 'quiz.dart';

/// The result of one answered question (124, 125, 126, 129).
final class AnswerRecord {
  const AnswerRecord({
    required this.questionId,
    required this.chosenIndex,
    required this.isCorrect,
    this.tries = 1,
    this.wasRevealed = false,
  });

  final String questionId;
  final int chosenIndex;
  final bool isCorrect;
  final int tries;
  final bool wasRevealed;

  AnswerRecord copyWith({
    String? questionId,
    int? chosenIndex,
    bool? isCorrect,
    int? tries,
    bool? wasRevealed,
  }) => AnswerRecord(
    questionId: questionId ?? this.questionId,
    chosenIndex: chosenIndex ?? this.chosenIndex,
    isCorrect: isCorrect ?? this.isCorrect,
    tries: tries ?? this.tries,
    wasRevealed: wasRevealed ?? this.wasRevealed,
  );
}

/// What kind of run an attempt is (v2 quiz player, QS1–QS4).
enum AttemptKind {
  /// A game from the quiz setup (123): its [GameMode], hearts, the
  /// wrong-answer sheet (129) and the results (132). QS2, QS3, QF3, QF4.
  game,

  /// A quiz the AI made from a reviewer (QS1, QF1, QF2, GQ): no hearts, a tap
  /// on an option checks it at once, and a wrong pick shows the answer.
  generated,

  /// Practice on the Mistake Bank's questions (QS4, QF5, QF6): no hearts,
  /// "Check answer", and a wrong pick shows the answer.
  mistakePractice,

  /// "Quiz me" on a sentence of the reader (RQ1–RQ3): one quick question,
  /// played as a generated quiz (a tap checks, a wrong pick shows the
  /// answer), that ends back in the reader instead of on a results page.
  readerQuiz,

  /// A quiz the class's instructor assigned (AQ1–AQ4): a tap records the
  /// answer and goes on, with no feedback (answers stay hidden until the due
  /// date), then a review before the attempt is submitted.
  assigned;

  /// Wrong answers cost a heart, and the run ends with the last one.
  bool get hasHearts => this == game;

  /// Finishing books study points and XP (132). The other runs are practice:
  /// their ends show no score (GQ28, CP12) or none at all (RQ2, RQ3).
  bool get awardsPoints => this == game;

  /// A tap on an option checks it at once, under a waiting "Tap an answer
  /// above" (QS1, RQ1), or records it and goes on (AQ1).
  bool get checksOnTap =>
      this == generated || this == readerQuiz || this == assigned;

  /// Each answer is shown right or wrong as it is given: in every run but an
  /// assigned quiz, whose answers wait for the due date. Only then is a
  /// wrong one filed in the Mistake Bank.
  bool get revealsAnswers => this != assigned;
}

/// One play-through of a quiz (124, 125, 126, 129, 132).
final class Attempt {
  const Attempt({
    required this.id,
    required this.quizId,
    this.kind = AttemptKind.game,
    this.mode = GameMode.standard,
    this.settings = const GameSettings(),
    this.format,
    this.answers = const [],
    this.heartsLeft = maxHearts,
    required this.startedAt,
    this.finishedAt,
    this.studyPointsEarned = 0,
    this.xpEarned = 0,
    this.correctCount = 0,
    this.total = 0,
  });

  /// Lives at the start of an attempt.
  static const maxHearts = 5;

  final String id;
  final String quizId;
  final AttemptKind kind;

  /// The game mode of an [AttemptKind.game] run.
  final GameMode mode;

  /// The game settings the run was started with (123).
  final GameSettings settings;

  /// The question type of a Standard game (D-37); null asks the questions
  /// as written.
  final QuizFormat? format;
  final List<AnswerRecord> answers;
  final int heartsLeft;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int studyPointsEarned;
  final int xpEarned;
  final int correctCount;
  final int total;

  /// Score as a whole percent, 0..100 (0 when total is 0).
  int get percent =>
      total <= 0 ? 0 : (correctCount * 100 / total).round().clamp(0, 100);

  Attempt copyWith({
    String? id,
    String? quizId,
    AttemptKind? kind,
    GameMode? mode,
    GameSettings? settings,
    QuizFormat? format,
    List<AnswerRecord>? answers,
    int? heartsLeft,
    DateTime? startedAt,
    DateTime? finishedAt,
    int? studyPointsEarned,
    int? xpEarned,
    int? correctCount,
    int? total,
  }) => Attempt(
    id: id ?? this.id,
    quizId: quizId ?? this.quizId,
    kind: kind ?? this.kind,
    mode: mode ?? this.mode,
    settings: settings ?? this.settings,
    format: format ?? this.format,
    answers: answers ?? this.answers,
    heartsLeft: heartsLeft ?? this.heartsLeft,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt ?? this.finishedAt,
    studyPointsEarned: studyPointsEarned ?? this.studyPointsEarned,
    xpEarned: xpEarned ?? this.xpEarned,
    correctCount: correctCount ?? this.correctCount,
    total: total ?? this.total,
  );
}
