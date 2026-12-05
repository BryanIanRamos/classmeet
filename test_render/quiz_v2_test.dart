import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The design's Tuesday evening, as in the 124 renders.
final _now = DateTime(2026, 11, 24, 19, 30);

/// A run on the sample quiz of [kind], with [done] questions already answered
/// right, that records answers like the fake (a wrong one costs a heart in a
/// game only).
class _Attempts implements AttemptRepository {
  _Attempts(AttemptKind kind, {int done = 0})
    : attempt = Attempt(
        id: 'run',
        quizId: sampleQuizId,
        kind: kind,
        mode: GameMode.reviewerQuest,
        answers: [
          for (final q in sampleIntroComputingQuestions.take(done))
            AnswerRecord(
              questionId: q.id,
              chosenIndex: q.correctIndex,
              isCorrect: true,
            ),
        ],
        startedAt: DateTime(2026),
        total: 20,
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

List<Override> _overrides(AttemptKind kind, {int done = 0}) => [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
  clockProvider.overrideWithValue(() => _now),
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

/// Question 2 (v2's "Which device is used to enter text…"): the right
/// option and a wrong one.
const _keyboard = 'Keyboard';
const _monitor = 'Monitor';

/// Question 1 of the sample quiz (the generated and practice frames show
/// other questions: their data comes in 15.4 and 15.5).
const _cpu = 'Central Processing Unit';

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
      prepare: (tester) => _tap(tester, _cpu),
    );
  });

  testWidgets('QF2 generated quiz incorrect answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF2_generated_quiz_incorrect_answer',
      _screen,
      overrides: _overrides(_generated),
      prepare: (tester) => _tap(tester, _monitor),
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
      prepare: (tester) => _answer(tester, _cpu),
    );
  });

  testWidgets('QF6 mistake practice incorrect answer', (tester) async {
    await renderScreen(
      tester,
      'quiz-feedback/QF6_mistake_practice_incorrect_answer',
      _screen,
      overrides: _overrides(_practice),
      prepare: (tester) => _answer(tester, _monitor),
    );
  });
}
