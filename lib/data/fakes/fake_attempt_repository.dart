import '../models/attempt.dart';
import '../models/create.dart';
import '../models/mistake.dart';
import '../models/quiz.dart';
import '../repositories/attempt_repository.dart';
import '../repositories/repository_exception.dart';
import '../repositories/wallet_repository.dart';
import 'fake_config.dart';
import 'fake_mistake_repository.dart';
import 'fake_quiz_repository.dart';
import 'fake_study_log.dart';
import 'samples/quiz_samples.dart';
import 'samples/reader_samples.dart';

/// In-memory [AttemptRepository]. Wrong and revealed answers go to the
/// [FakeMistakeRepository], practice answers to its streaks; finishing books
/// points and XP in the wallet; first answers and finished quizzes go to
/// the [FakeStudyLog] (D-46). Mistake practice runs on a practice set the
/// fake adds to the [FakeQuizRepository].
///
/// Seeds `attempt-0` (12/20, 60%) and `attempt-1` (16/20, 80%, +8 study
/// points, +40 XP) on the sample quiz, as in 132.
class FakeAttemptRepository implements AttemptRepository {
  FakeAttemptRepository(
    this._config, {
    required this._quizzes,
    required this._mistakes,
    required this._wallet,
    DateTime Function()? clock,
    FakeStudyLog? log,
  }) : _clock = clock ?? DateTime.now,
       _log = log ?? FakeStudyLog();

  final FakeConfig _config;
  final FakeQuizRepository _quizzes;
  final FakeMistakeRepository _mistakes;
  final WalletRepository _wallet;
  final DateTime Function() _clock;

  /// Where each first answer and each finished quiz goes, for the live
  /// progress and leaderboard (D-46).
  final FakeStudyLog _log;

  final Map<String, Attempt> _attempts = {
    'attempt-0': Attempt(
      id: 'attempt-0',
      quizId: sampleQuizId,
      startedAt: DateTime(2026, 11, 10, 9),
      finishedAt: DateTime(2026, 11, 10, 9, 8),
      correctCount: 12,
      total: 20,
    ),
    'attempt-1': Attempt(
      id: 'attempt-1',
      quizId: sampleQuizId,
      startedAt: DateTime(2026, 11, 17, 9),
      finishedAt: DateTime(2026, 11, 17, 9, 7),
      studyPointsEarned: 8,
      xpEarned: 40,
      correctCount: 16,
      total: 20,
    ),
  };
  var _nextId = 2;
  var _nextPractice = 1;
  var _nextQuick = 1;

  Attempt _find(String id) =>
      _attempts[id] ?? (throw RepositoryException('Attempt "$id" not found'));

  @override
  Future<Attempt> startAttempt({
    required String quizId,
    required GameMode mode,
    required GameSettings settings,
    AttemptKind kind = AttemptKind.game,
    QuizFormat? format,
    int? total,
  }) async {
    final quiz = await _quizzes.fetchQuiz(quizId);
    return _config.answer('startAttempt', () {
      final attempt = Attempt(
        id: 'attempt-${_nextId++}',
        quizId: quizId,
        kind: kind,
        mode: mode,
        settings: settings,
        format: format,
        startedAt: _clock(),
        total: total ?? quiz.questionCount,
      );
      return _attempts[attempt.id] = attempt;
    });
  }

  /// The practice set is a snapshot of the due questions that can be
  /// practised ([FakeMistakeRepository.practiceSet]), each under the
  /// category "ITE13 · Missed 3 times", as a quiz "Mistake practice" of
  /// [classCode] (or of the first question's class).
  @override
  Future<Attempt?> startMistakePractice({String? classCode}) =>
      _config.answer<Attempt?>('startMistakePractice', () {
        final set = _mistakes.practiceSet(classCode: classCode);
        if (set.isEmpty) return null;
        final quiz = Quiz(
          id: 'practice-${_nextPractice++}',
          title: 'Mistake practice',
          classCode: classCode ?? set.first.$1.classCode,
          questionCount: set.length,
          difficulty: Difficulty.mixed,
        );
        _quizzes.addPracticeSet(quiz, [
          for (final (entry, question) in set)
            question.copyWith(category: missedLabel(entry)),
        ]);
        final attempt = Attempt(
          id: 'attempt-${_nextId++}',
          quizId: quiz.id,
          kind: AttemptKind.mistakePractice,
          startedAt: _clock(),
          total: quiz.questionCount,
        );
        return _attempts[attempt.id] = attempt;
      }, empty: () => null);

  /// The reader quiz is the material's question of
  /// [sampleReaderQuizQuestions] (the same whatever the sentence: the fake
  /// writes no question), under its source as the category ("Week 1 ·
  /// Computer Basics", RQ1), as a quiz "Quick practice". An unknown material
  /// is an error.
  @override
  Future<Attempt?> startReaderQuiz({
    required String materialId,
    required String text,
  }) => _config.answer<Attempt?>('startReaderQuiz', () {
    if (!sampleMaterialLabels.containsKey(materialId)) {
      throw RepositoryException('Unknown material "$materialId"');
    }
    final question = sampleReaderQuizQuestions[materialId];
    if (question == null) return null;
    final quiz = Quiz(
      id: 'quick-${_nextQuick++}',
      title: readerQuizTitle,
      classCode: sampleIntroComputingQuiz.classCode,
      questionCount: 1,
      difficulty: Difficulty.mixed,
    );
    _quizzes.addPracticeSet(quiz, [
      question.copyWith(category: question.sourceLabel ?? question.category),
    ]);
    final attempt = Attempt(
      id: 'attempt-${_nextId++}',
      quizId: quiz.id,
      kind: AttemptKind.readerQuiz,
      startedAt: _clock(),
      total: quiz.questionCount,
    );
    return _attempts[attempt.id] = attempt;
  }, empty: () => null);

  /// The title of a reader quiz's quiz (RQ1's bar says the same).
  static const readerQuizTitle = 'Quick practice';

  /// "ITE13 · Missed 3 times" (QS4's line above the question, in capitals
  /// there), or "… · Missed 1 time", as the Mistake Bank's rows say it.
  static String missedLabel(MistakeEntry entry) {
    final n = entry.missCount;
    return '${entry.classCode} · Missed $n ${n == 1 ? 'time' : 'times'}';
  }

  @override
  Future<Attempt> fetchAttempt(String attemptId) =>
      _config.answer('fetchAttempt', () => _find(attemptId));

  /// A wrong answer costs a heart in a game ([AttemptKind.hasHearts]); a
  /// reveal after a wrong answer does not cost another. A wrong or revealed
  /// answer is recorded as a miss once per question and attempt. In mistake
  /// practice the first answer to a question goes to its streak instead
  /// (right: one more in a row; wrong or revealed: another miss); a question
  /// the bank does not hold is left alone. An assigned quiz files nothing:
  /// its answers stay hidden ([AttemptKind.revealsAnswers]).
  @override
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer) async {
    final attempt = _find(attemptId);
    final quiz = await _quizzes.fetchQuiz(attempt.quizId);
    final questions = await _quizzes.fetchQuestions(attempt.quizId);
    final question = questions.firstWhere(
      (q) => q.id == answer.questionId,
      orElse: () =>
          throw RepositoryException('Question "${answer.questionId}" unknown'),
    );
    return _config.answer('recordAnswer', () {
      final current = _find(attemptId);
      final i = current.answers.indexWhere(
        (a) => a.questionId == answer.questionId,
      );
      final before = i < 0 ? null : current.answers[i];
      final missed = !answer.isCorrect || answer.wasRevealed;
      if (before == null) {
        _log.addAnswer(
          LoggedAnswer(
            at: _clock(),
            quizId: quiz.id,
            quizTitle: quiz.title,
            classCode: quiz.classCode,
            questionId: question.id,
            correct: !missed,
            topic: question.topic,
          ),
        );
      }
      if (current.kind == AttemptKind.mistakePractice) {
        if (before == null) {
          _mistakes.notePractice(question.id, correct: !missed);
        }
      } else if (current.kind.revealsAnswers) {
        final alreadyMissed =
            before != null && (!before.isCorrect || before.wasRevealed);
        if (missed && !alreadyMissed) {
          _mistakes.recordMiss(
            questionId: question.id,
            prompt: question.prompt,
            classCode: quiz.classCode,
            question: question,
          );
        }
      }
      final answers = [...current.answers];
      if (i < 0) {
        answers.add(answer);
      } else {
        answers[i] = answer;
      }
      final costsHeart =
          current.kind.hasHearts && !answer.isCorrect && !answer.wasRevealed;
      return _attempts[attemptId] = current.copyWith(
        answers: answers,
        heartsLeft: costsHeart
            ? (current.heartsLeft - 1).clamp(0, Attempt.maxHearts)
            : current.heartsLeft,
      );
    });
  }

  /// Awards a game by score: study points = percent / 10 (rounded down) and
  /// XP = percent / 2, so 16/20 (80%) earns +8 study points and +40 XP (132)
  /// and a perfect run +10 and +50. Practice runs (a generated quiz, mistake
  /// practice: [AttemptKind.awardsPoints] is false) are counted but earn
  /// nothing. Finishing twice books the points once.
  @override
  Future<Attempt> finishAttempt(String attemptId) async {
    var award = false;
    final finished = await _config.answer('finishAttempt', () {
      final current = _find(attemptId);
      if (current.finishedAt != null) return current;
      award = current.kind.awardsPoints;
      final correct = current.answers.where((a) => a.isCorrect).length;
      final scored = current.copyWith(correctCount: correct);
      return _attempts[attemptId] = scored.copyWith(
        finishedAt: _clock(),
        studyPointsEarned: award ? scored.percent ~/ 10 : 0,
        xpEarned: award ? scored.percent ~/ 2 : 0,
      );
    });
    if (award) {
      _log.addFinished(finished);
      await _wallet.earn(
        studyPoints: finished.studyPointsEarned,
        xp: finished.xpEarned,
      );
    }
    return finished;
  }

  /// The latest finished attempt on the same quiz that started earlier.
  @override
  Future<Attempt?> fetchPreviousAttempt(String attemptId) =>
      _config.answer<Attempt?>('fetchPreviousAttempt', () {
        final current = _find(attemptId);
        final earlier =
            _attempts.values
                .where(
                  (a) =>
                      a.quizId == current.quizId &&
                      a.finishedAt != null &&
                      a.startedAt.isBefore(current.startedAt),
                )
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return earlier.isEmpty ? null : earlier.first;
      }, empty: () => null);
}
