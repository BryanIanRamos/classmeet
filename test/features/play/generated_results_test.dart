import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/generated_results.dart';
import 'package:classmeet/features/play/presentation/widgets/question_options.dart';
import 'package:classmeet/features/play/presentation/widgets/results_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

const _quizId = 'number-systems';
final _back = find.bySemanticsLabel('Back');

/// Plays the Number Systems quiz through the repository as a generated run
/// (every answer right) and returns the finished attempt's id.
Future<String> _finishedRun(WidgetTester tester) async {
  final attempts = container(tester).read(attemptRepositoryProvider);
  final quizzes = container(tester).read(quizRepositoryProvider);
  late String id;
  await tester.runAsync(() async {
    final attempt = await attempts.startAttempt(
      quizId: _quizId,
      mode: GameMode.standard,
      settings: const GameSettings(),
      kind: AttemptKind.generated,
    );
    for (final q in await quizzes.fetchQuestions(_quizId)) {
      await attempts.recordAnswer(
        attempt.id,
        AnswerRecord(
          questionId: q.id,
          chosenIndex: q.correctIndex,
          isCorrect: true,
        ),
      );
    }
    await attempts.finishAttempt(attempt.id);
    id = attempt.id;
  });
  return id;
}

/// The app on Home, with the results of a finished generated run pushed
/// over it (or, with [deepLink], gone to on their own).
Future<String> _openResults(
  WidgetTester tester, {
  bool deepLink = false,
  Size size = const Size(428, 926),
}) async {
  await pumpHome(tester, size: size);
  final id = await _finishedRun(tester);
  if (deepLink) {
    router(tester).go(Routes.quizResults(id));
  } else {
    unawaited(router(tester).push(Routes.quizResults(id)));
  }
  await tester.pumpAndSettle();
  return id;
}

void main() {
  group('GeneratedResults (GQ28)', () {
    test('names the quiz without its week', () {
      expect(
        GeneratedResults.nameOf('Week 2: Number Systems Quiz'),
        'Number Systems Quiz',
      );
      expect(
        GeneratedResults.nameOf('Intro to Computing Quiz'),
        'Intro to Computing Quiz',
      );
      expect(GeneratedResults.nameOf('Week 1: '), 'Week 1: ');
      expect(
        GeneratedResults.bodyOf(10),
        'You reached the end of this 10-question practice quiz.',
      );
      expect(GeneratedResults.reviewedOf(1), '1 question reviewed');
    });

    testWidgets('a generated run ends on the score-free page', (tester) async {
      await _openResults(tester);
      expect(find.byType(GeneratedResults), findsOneWidget);
      expect(find.text('Quiz results'), findsOneWidget);
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.eyebrow, card.title, card.body),
        (
          'GENERATED QUIZ COMPLETE',
          'Number Systems Quiz',
          'You reached the end of this 10-question practice quiz.',
        ),
      );
      final rows = tester
          .widgetList<AppInfoRow>(find.byType(AppInfoRow))
          .map((r) => (r.title, r.caption, r.onTap))
          .toList();
      expect(rows, [
        ('10 questions reviewed', 'Week 2 · Number Systems', null),
        (
          'What next?',
          'Use your Mistake Bank to revisit concepts that need more practice.',
          null,
        ),
      ]);
      expect(find.text('Open Mistake Bank'), findsOneWidget);
      // No score, points, XP or leaderboard (132's parts).
      expect(find.byType(ResultsHero), findsNothing);
      expect(find.text('Nice work!'), findsNothing);
      expect(find.textContaining('XP'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets("a link to a reader quiz's results shows this page", (
      tester,
    ) async {
      await pumpHome(tester);
      final attempts = container(tester).read(attemptRepositoryProvider);
      late String id;
      await tester.runAsync(() async {
        final attempt = (await attempts.startReaderQuiz(
          materialId: 'week-1',
          text: 'Typing on a keyboard provides input.',
        ))!;
        await attempts.finishAttempt(attempt.id);
        id = attempt.id;
      });
      router(tester).go(Routes.quizResults(id));
      await tester.pumpAndSettle();
      expect(find.byType(GeneratedResults), findsOneWidget);
      expect(find.text('1 question reviewed'), findsOneWidget);
      expect(find.byType(ResultsHero), findsNothing);
    });

    testWidgets('Open Mistake Bank opens 127, and Back returns', (
      tester,
    ) async {
      final id = await _openResults(tester);
      await tester.tap(find.text('Open Mistake Bank'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizResults(id));
    });

    testWidgets('Back pops to the page under the results', (tester) async {
      await _openResults(tester);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a deep link has Play under it', (tester) async {
      await _openResults(tester, deepLink: true);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.play);
    });

    testWidgets('fits 360 wide with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openResults(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      expect(find.text('Open Mistake Bank'), findsOneWidget);
    });
  });

  group('Generated quiz, from CS5 to GQ28', () {
    testWidgets('ten taps and See results end on GQ28', (tester) async {
      await pumpHome(tester);
      router(tester).go(Routes.studyQuizzes);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week 2: Number Systems Quiz  ›'));
      await tester.pumpAndSettle();

      final questions = await tester.runAsync(
        () => container(
          tester,
        ).read(quizRepositoryProvider).fetchQuestions(_quizId),
      );
      for (final (i, q) in questions!.indexed) {
        expect(find.text('Question ${i + 1} of 10'), findsOneWidget);
        expect(find.text(QuestionScreen.tapLabel), findsOneWidget);
        // A tap checks at once (QS1 → QF1); wrong on even questions.
        final pick = i.isEven ? (q.correctIndex + 1) % 4 : q.correctIndex;
        await tester.tap(
          find.descendant(
            of: find.byType(QuestionOptions),
            matching: find.text(q.options[pick]),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(i.isEven ? 'Not quite' : 'Correct!'),
          findsOneWidget,
          reason: 'question ${i + 1}',
        );
        expect(find.text('Week 2 · Number Systems'), findsOneWidget);
        final next = i == 9
            ? QuestionScreen.seeResultsLabel
            : QuestionScreen.nextLabel;
        await tester.ensureVisible(find.text(next));
        await tester.tap(find.text(next));
        await tester.pumpAndSettle();
      }
      expect(find.byType(QuizResultsScreen), findsOneWidget);
      expect(find.byType(GeneratedResults), findsOneWidget);
      expect(find.text('10 questions reviewed'), findsOneWidget);

      // The results replaced the run: Back ("Exit quiz") is CS5.
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyQuizzes);
    });
  });
}
