import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/assigned_results.dart';
import 'package:classmeet/features/play/presentation/widgets/assigned_review.dart';
import 'package:classmeet/features/play/presentation/widgets/results_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

/// Home with an assigned run of Quiz 4 pushed over it, on the real fakes.
Future<String> _openRun(WidgetTester tester, {Size? size}) async {
  await pumpHome(tester, size: size ?? const Size(428, 926));
  final attempts = container(tester).read(attemptRepositoryProvider);
  late String id;
  await tester.runAsync(() async {
    id = (await attempts.startAttempt(
      quizId: normalizationQuizId,
      mode: GameMode.standard,
      settings: const GameSettings(),
      kind: AttemptKind.assigned,
    )).id;
  });
  unawaited(router(tester).push(Routes.question(id)));
  await tester.pumpAndSettle();
  return id;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('AssignedResults (AQ4)', () {
    test('words the answers row', () {
      expect(
        AssignedResults.answersOf(2),
        '2 sample answers · No grade recorded',
      );
      expect(
        AssignedResults.answersOf(1),
        '1 sample answer · No grade recorded',
      );
      expect(
        AssignedReview.bodyOf(1, 2),
        'You answered 1 of 2 sample questions. '
        'Submit to see the confirmation.',
      );
      expect(
        AssignedReview.quizCaptionOf('ITE13', 2),
        'ITE13 · 2 sample questions',
      );
    });

    testWidgets('two taps, the review, Submit: the submission page', (
      tester,
    ) async {
      final id = await _openRun(tester);
      expect(find.text('Sample question 1 of 2'), findsOneWidget);
      await _tap(tester, 'Reduce repeated data');
      await _tap(tester, 'Store one value in each cell');
      expect(find.byType(AssignedReview), findsOneWidget);

      await _tap(tester, AssignedReview.submitLabel);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(location(tester), Routes.quizResults(id));
      expect(find.byType(AssignedResults), findsOneWidget);
      expect(find.text('Submission'), findsOneWidget);
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.eyebrow, card.title, card.body),
        (
          'ASSIGNED QUIZ · PREVIEW',
          'Sample attempt submitted',
          'You finished the assigned quiz demo. '
              'Nothing was sent to your instructor.',
        ),
      );
      final rows = tester
          .widgetList<AppInfoRow>(find.byType(AppInfoRow))
          .map((r) => (r.title, r.caption))
          .toList();
      expect(rows, [
        ('Quiz 4: Normalization', '2 sample answers · No grade recorded'),
        (
          'Answer review',
          'On a real attempt, answers and comments unlock after the due '
              'date.',
        ),
      ]);
      // No score, points or XP.
      expect(find.byType(ResultsHero), findsNothing);
      expect(find.textContaining('XP'), findsNothing);
      expect(find.textContaining('%'), findsNothing);

      // CF4 (the class's quizzes) comes with Phase 20: back for now.
      await _tap(tester, AssignedResults.classQuizzesLabel);
      expect(location(tester), Routes.home);
    });

    testWidgets('reopening a run with every answer opens its review', (
      tester,
    ) async {
      final id = await _openRun(tester);
      await _tap(tester, 'Reduce repeated data');
      await _tap(tester, 'Store one value in each cell');
      router(tester).go(Routes.question(id));
      await tester.pumpAndSettle();
      expect(find.byType(AssignedReview), findsOneWidget);
    });

    testWidgets('the submission page fits 360 wide with large text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openRun(tester, size: const Size(360, 640));
      await _tap(tester, 'Reduce repeated data');
      await _tap(tester, 'Store one value in each cell');
      await _tap(tester, AssignedReview.submitLabel);
      expect(find.byType(AssignedResults), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
