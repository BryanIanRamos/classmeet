import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The design's Tuesday evening, so the comments' ages are "3 days ago" and
/// "1 hr ago" as in 126.
final _now = DateTime(2026, 11, 24, 19, 30);

/// A run on the sample quiz in Reviewer Quest, with every heart, that records
/// answers like the fake (a wrong one costs a heart).
class _Attempts implements AttemptRepository {
  Attempt attempt = Attempt(
    id: 'run',
    quizId: 'intro-computing',
    mode: GameMode.reviewerQuest,
    startedAt: DateTime(2026),
    total: 20,
  );

  @override
  Future<Attempt> fetchAttempt(String attemptId) async => attempt;

  @override
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer) async {
    return attempt = attempt.copyWith(
      answers: [...attempt.answers, answer],
      heartsLeft: !answer.isCorrect && !answer.wasRevealed
          ? attempt.heartsLeft - 1
          : attempt.heartsLeft,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<Override> _overrides() => [
  fakeConfigProvider.overrideWithValue(FakeConfig.instant),
  clockProvider.overrideWithValue(() => _now),
  // A new run for each size and each render.
  attemptRepositoryProvider.overrideWith((ref) => _Attempts()),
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

void main() {
  testWidgets('124 question', (tester) async {
    await renderScreen(
      tester,
      'play/124_question',
      _screen,
      overrides: _overrides(),
    );
  });

  testWidgets('125 correct state', (tester) async {
    await renderScreen(
      tester,
      'play/125_correct_state',
      _screen,
      overrides: _overrides(),
      prepare: (tester) => _answer(tester, 'Central Processing Unit'),
    );
  });

  testWidgets('126 revealed state', (tester) async {
    await renderScreen(
      tester,
      'play/126_revealed_state',
      _screen,
      overrides: _overrides(),
      fullPage: true, // the frame is 1059 tall
      prepare: (tester) async {
        await _answer(tester, 'Monitor');
        await _tap(tester, 'Reveal answer & comments');
      },
    );
  });

  testWidgets('leave the quiz sheet (GAP-33)', (tester) async {
    await renderScreen(
      tester,
      'play/124_leave_sheet',
      _screen,
      overrides: _overrides(),
      prepare: (tester) async {
        await _answer(tester, 'Central Processing Unit');
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('129 wrong answer sheet', (tester) async {
    await renderScreen(
      tester,
      'play/129_wrong_answer_sheet',
      _screen,
      overrides: _overrides(),
      prepare: (tester) => _answer(tester, 'Monitor'),
    );
  });
}
