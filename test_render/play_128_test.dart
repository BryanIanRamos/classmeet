import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The design's Tuesday evening, so the comments' ages are "3 days ago" and
/// "1 hr ago" as in 128.
final _now = DateTime(2026, 11, 24, 19, 30);

/// The design's frame: the sheet (928) is 928 of its 1076.
const _figmaHeight = 1076.0;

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

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('128 discussion sheet', (tester) async {
    await renderScreen(
      tester,
      'play/128_discussion_sheet',
      const QuestionScreen(attemptId: 'run'),
      overrides: _overrides(),
      prepare: (tester) async {
        await _tap(tester, 'Monitor');
        await _tap(tester, 'Check answer');
        await _tap(tester, 'Reveal answer & comments');
        // At 428 the frame is the design's 1076 tall, so the sheet is its 928.
        if (tester.view.physicalSize.width == 428 * renderPixelRatio) {
          tester.view.physicalSize = const Size(428, _figmaHeight) * 2;
          await tester.pumpAndSettle();
        }
        await _tap(tester, 'View all');
      },
    );
  });
}
