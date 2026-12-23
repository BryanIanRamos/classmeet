import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/samples/mistake_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_quizzes_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The design's Tuesday evening, as in the 124 renders.
final _now = DateTime(2026, 11, 24, 19, 30);

/// The practice set of the sample bank (QS4, QF5, QF6, CP12): its RAM
/// question, under the line the attempt fake gives it.
const _practiceQuizId = 'practice-1';
final _practiceQuestions = [
  sampleMistakeQuestions.values.single.copyWith(
    category: 'ITE13 · Missed 3 times',
  ),
];

/// The reader quiz on week 1 (RQ1–RQ3): its keyboard question, under its
/// source as the attempt fake serves it.
const _readerQuizId = 'quick-1';
final _readerQuestions = [
  sampleReaderQuizQuestions['week-1']!.copyWith(
    category: sampleIntroComputingSource,
  ),
];

/// A generated run plays the Week 2 Number Systems quiz (QS1, QF1, QF2,
/// GQ), mistake practice its set, a reader quiz its one question, and a game
/// the sample quiz.
List<Question> _questionsOf(AttemptKind kind) => switch (kind) {
  AttemptKind.generated => sampleNumberSystemsQuestions,
  AttemptKind.mistakePractice => _practiceQuestions,
  AttemptKind.readerQuiz => _readerQuestions,
  AttemptKind.assigned => sampleNormalizationQuestions,
  AttemptKind.game => sampleIntroComputingQuestions,
};

String _quizIdOf(AttemptKind kind) => switch (kind) {
  AttemptKind.generated => numberSystemsQuizId,
  AttemptKind.mistakePractice => _practiceQuizId,
  AttemptKind.readerQuiz => _readerQuizId,
  AttemptKind.assigned => normalizationQuizId,
  AttemptKind.game => sampleQuizId,
};

/// The quiz fake, also serving the practice set and the reader quiz.
Override _quizzes() => quizRepositoryProvider.overrideWith(
  (ref) => FakeQuizRepository(FakeConfig.instant)
    ..addPracticeSet(
      Quiz(
        id: _practiceQuizId,
        title: 'Mistake practice',
        classCode: 'ITE13',
        questionCount: _practiceQuestions.length,
        difficulty: Difficulty.mixed,
      ),
      _practiceQuestions,
    )
    ..addPracticeSet(
      Quiz(
        id: _readerQuizId,
        title: 'Quick practice',
        classCode: 'ITE13',
        questionCount: _readerQuestions.length,
        difficulty: Difficulty.mixed,
      ),
      _readerQuestions,
    ),
);

/// A run of [kind] (on its quiz, [_questionsOf]), with [done] questions
/// already answered right, that records answers like the fake (a wrong one
/// costs a heart in a game only).
class _Attempts implements AttemptRepository {
  _Attempts(AttemptKind kind, {int done = 0})
    : attempt = Attempt(
        id: 'run',
        quizId: _quizIdOf(kind),
        kind: kind,
        mode: GameMode.reviewerQuest,
        answers: [
          for (final q in _questionsOf(kind).take(done))
            AnswerRecord(
              questionId: q.id,
              chosenIndex: q.correctIndex,
              isCorrect: true,
            ),
        ],
        startedAt: DateTime(2026),
        total: _questionsOf(kind).length,
      );

  Attempt attempt;

  @override
  Future<Attempt> fetchAttempt(String attemptId) async => attempt;

  @override
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer) async {
    return attempt = attempt.copyWith(
      answers: [
        for (final a in attempt.answers)
          if (a.questionId != answer.questionId) a,
        answer,
      ],
      heartsLeft:
          attempt.kind.hasHearts && !answer.isCorrect && !answer.wasRevealed
          ? attempt.heartsLeft - 1
          : attempt.heartsLeft,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A finished generated run on the Number Systems quiz, for its results
/// (GQ28).
class _FinishedGenerated implements AttemptRepository {
  final attempt = Attempt(
    id: 'run',
    quizId: numberSystemsQuizId,
    kind: AttemptKind.generated,
    startedAt: DateTime(2026, 11, 24, 19),
    finishedAt: DateTime(2026, 11, 24, 19, 12),
    correctCount: 8,
    total: 10,
  );

  @override
  Future<Attempt> fetchAttempt(String attemptId) async => attempt;

  @override
  Future<Attempt?> fetchPreviousAttempt(String attemptId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A finished practice run on the sample bank's set, its RAM question
/// answered right, for its results (CP12).
class _FinishedPractice implements AttemptRepository {
  final attempt = Attempt(
    id: 'run',
    quizId: _practiceQuizId,
    kind: AttemptKind.mistakePractice,
    answers: [
      for (final q in _practiceQuestions)
        AnswerRecord(
          questionId: q.id,
          chosenIndex: q.correctIndex,
          isCorrect: true,
        ),
    ],
    startedAt: DateTime(2026, 11, 24, 19),
    finishedAt: DateTime(2026, 11, 24, 19, 2),
    correctCount: 1,
    total: 1,
  );

  @override
  Future<Attempt> fetchAttempt(String attemptId) async => attempt;

  @override
  Future<Attempt?> fetchPreviousAttempt(String attemptId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A submitted assigned quiz, both sample questions answered, for its
/// submission page (AQ4).
class _SubmittedAssigned implements AttemptRepository {
  final attempt = Attempt(
    id: 'run',
    quizId: normalizationQuizId,
    kind: AttemptKind.assigned,
    answers: [
      for (final q in sampleNormalizationQuestions)
        AnswerRecord(
          questionId: q.id,
          chosenIndex: q.correctIndex,
          isCorrect: true,
        ),
    ],
    startedAt: DateTime(2026, 11, 24, 19),
    finishedAt: DateTime(2026, 11, 24, 19, 4),
    correctCount: 2,
    total: 2,
  );

  @override
  Future<Attempt> fetchAttempt(String attemptId) async => attempt;

  @override
  Future<Attempt?> fetchPreviousAttempt(String attemptId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<Override> _overrides(AttemptKind kind, {int done = 0}) => [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
  clockProvider.overrideWithValue(() => _now),
  _quizzes(),
  // A new run for each size and each render.
  attemptRepositoryProvider.overrideWith((ref) => _Attempts(kind, done: done)),
];

const _screen = QuestionScreen(attemptId: 'run');

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Picks [option] and checks it.
Future<void> _answer(WidgetTester tester, String option) async {
  await _tap(tester, option);
  await _tap(tester, 'Check answer');
}

const _game = AttemptKind.game;
const _generated = AttemptKind.generated;
const _practice = AttemptKind.mistakePractice;
const _reader = AttemptKind.readerQuiz;
const _assigned = AttemptKind.assigned;

/// Question 2 (v2's "Which device is used to enter text…"): the right
/// option and a wrong one.
const _keyboard = 'Keyboard';
const _monitor = 'Monitor';

/// The practice set's RAM question (QF5, QF6): the right option and the
/// wrong one QF6 picks.
const _ram = 'Random Access Memory';
const _readAccess = 'Read Access Memory';

/// Question 1 of the Number Systems quiz (QS1): "What is the decimal value of
/// the binary number 1010?", right and wrong.
const _ten = '10';
const _eight = '8';

void main() {
  testWidgets('QS1 generated quiz first question', (tester) async {
    await renderScreen(
      tester,
      'quiz-states/QS1_generated_quiz_first_question',
      _screen,
      overrides: _overrides(_generated),
    );
  });

  testWidgets('QS2 quiz player next question', (tester) async {
    await renderScreen(
      tester,
      'quiz-states/QS2_quiz_player_next_question',
      _screen,
      overrides: _overrides(_game, done: 1),
    );
  });

  testWidgets('QS3 quiz player final question', (tester) async {
    await renderScreen(
      tester,
      'quiz-states/QS3_quiz_player_final_question',
      _screen,
      overrides: _overrides(_game, done: 19),
      // The pick, not yet checked: the button reads "Check answer", where
      // the frame already says "Finish quiz" (INC-62).
      prepare: (tester) {
        final last = sampleIntroComputingQuestions.last;
        return _tap(tester, last.options[last.correctIndex]);
      },
    );
  });

  testWidgets('QS4 mistake practice first question', (tester) async {
    await renderScreen(
      tester,
      'quiz-states/QS4_mistake_practice_first_question',
      _screen,
      overrides: _overrides(_practice),
    );
  });

  testWidgets('QF1 generated quiz correct answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF1_generated_quiz_correct_answer',
      _screen,
      overrides: _overrides(_generated),
      prepare: (tester) => _tap(tester, _ten),
    );
  });

  testWidgets('QF2 generated quiz incorrect answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF2_generated_quiz_incorrect_answer',
      _screen,
      overrides: _overrides(_generated),
      // The frame marks the right answer only (any wrong tap leads to it);
      // the app also marks the pick (INC-61).
      prepare: (tester) => _tap(tester, _eight),
    );
  });

  testWidgets('GQ25 generated quiz 10 of 10 question', (tester) async {
    await renderScreen(
      tester,
      'quiz-continuation/GQ25_generated_quiz_10_of_10_question',
      _screen,
      overrides: _overrides(_generated, done: 9),
    );
  });

  testWidgets('GQ27 generated quiz 10 of 10 incorrect', (tester) async {
    await renderScreen(
      tester,
      'quiz-continuation/GQ27_generated_quiz_10_of_10_incorrect',
      _screen,
      overrides: _overrides(_generated, done: 9),
      prepare: (tester) => _tap(tester, '12'),
    );
  });

  testWidgets('GQ28 generated quiz results', (tester) async {
    await renderScreen(
      tester,
      'quiz-continuation/GQ28_generated_quiz_results',
      const QuizResultsScreen(attemptId: 'run'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        attemptRepositoryProvider.overrideWith((ref) => _FinishedGenerated()),
      ],
    );
  });

  testWidgets('CS5 quizzes your quizzes', (tester) async {
    await renderScreen(
      tester,
      'classes-study/CS5_quizzes_your_quizzes',
      const YourQuizzesScreen(),
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
  });

  testWidgets('QF3 reviewer quest correct answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF3_reviewer_quest_correct_answer',
      _screen,
      overrides: _overrides(_game, done: 1),
      prepare: (tester) => _answer(tester, _keyboard),
    );
  });

  testWidgets('QF4 reviewer quest incorrect answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF4_reviewer_quest_incorrect_answer',
      _screen,
      overrides: _overrides(_game, done: 1),
      fullPage: true, // the discussion stays under the card (INC-43)
      prepare: (tester) async {
        await _answer(tester, _monitor);
        await _tap(tester, 'Reveal answer & comments');
      },
    );
  });

  testWidgets('QF5 mistake practice correct answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF5_mistake_practice_correct_answer',
      _screen,
      overrides: _overrides(_practice),
      prepare: (tester) => _answer(tester, _ram),
    );
  });

  testWidgets('QF6 mistake practice incorrect answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF6_mistake_practice_incorrect_answer',
      _screen,
      overrides: _overrides(_practice),
      prepare: (tester) => _answer(tester, _readAccess),
    );
  });

  testWidgets('RQ1 reader quiz question', (tester) async {
    await renderScreen(
      tester,
      'reader-quiz-formats/RQ1_reader_quiz_question',
      _screen,
      overrides: _overrides(_reader),
    );
  });

  testWidgets('RQ2 reader quiz correct', (tester) async {
    await renderScreen(
      tester,
      'reader-quiz-formats/RQ2_reader_quiz_correct',
      _screen,
      overrides: _overrides(_reader),
      prepare: (tester) => _tap(tester, _keyboard),
    );
  });

  testWidgets('RQ3 reader quiz incorrect', (tester) async {
    await renderScreen(
      tester,
      'reader-quiz-formats/RQ3_reader_quiz_incorrect',
      _screen,
      overrides: _overrides(_reader),
      // The frame marks the right answer only (any wrong tap leads to it);
      // the app also marks the pick (INC-61).
      prepare: (tester) => _tap(tester, _monitor),
    );
  });

  testWidgets('AQ1 assigned quiz demo question 1', (tester) async {
    await renderScreen(
      tester,
      'assigned-quiz/AQ1_assigned_quiz_demo_question_1',
      _screen,
      overrides: _overrides(_assigned),
    );
  });

  testWidgets('AQ2 assigned quiz demo question 2', (tester) async {
    await renderScreen(
      tester,
      'assigned-quiz/AQ2_assigned_quiz_demo_question_2',
      _screen,
      overrides: _overrides(_assigned, done: 1),
    );
  });

  testWidgets('AQ3 assigned quiz demo review', (tester) async {
    await renderScreen(
      tester,
      'assigned-quiz/AQ3_assigned_quiz_demo_review',
      _screen,
      overrides: _overrides(_assigned, done: 2),
    );
  });

  testWidgets('AQ4 assigned quiz demo submitted', (tester) async {
    await renderScreen(
      tester,
      'assigned-quiz/AQ4_assigned_quiz_demo_submitted',
      const QuizResultsScreen(attemptId: 'run'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        _quizzes(),
        attemptRepositoryProvider.overrideWith((ref) => _SubmittedAssigned()),
      ],
    );
  });

  testWidgets('CP12 mistake practice complete', (tester) async {
    await renderScreen(
      tester,
      'creation-practice/CP12_mistake_practice_complete_good_practice_today',
      const QuizResultsScreen(attemptId: 'run'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        _quizzes(),
        attemptRepositoryProvider.overrideWith((ref) => _FinishedPractice()),
      ],
    );
  });
}
