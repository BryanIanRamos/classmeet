import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/data/fakes/samples/mistake_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/practice_results.dart';
import 'package:classmeet/features/play/presentation/widgets/question_options.dart';
import 'package:classmeet/features/play/presentation/widgets/results_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

final _back = find.bySemanticsLabel('Back');
final _toBank = find.text(PracticeResults.mistakeBankLabel);

/// The RAM question of the sample bank: the one it can practise.
final _ram = sampleMistakeQuestions.values.single;

/// Practises the sample bank through the repository (the RAM question,
/// answered right unless [correct] is false) and returns the finished
/// attempt's id.
Future<String> _finishedPractice(
  WidgetTester tester, {
  bool correct = true,
}) async {
  final attempts = container(tester).read(attemptRepositoryProvider);
  final quizzes = container(tester).read(quizRepositoryProvider);
  late String id;
  await tester.runAsync(() async {
    final attempt = (await attempts.startMistakePractice())!;
    for (final q in await quizzes.fetchQuestions(attempt.quizId)) {
      final pick = correct ? q.correctIndex : (q.correctIndex + 1) % 4;
      await attempts.recordAnswer(
        attempt.id,
        AnswerRecord(
          questionId: q.id,
          chosenIndex: pick,
          isCorrect: correct,
          wasRevealed: !correct,
        ),
      );
    }
    await attempts.finishAttempt(attempt.id);
    id = attempt.id;
  });
  return id;
}

/// The app on Home with the Mistake Bank over it (unless [deepLink]), and
/// the results of a finished practice run pushed over that (or, with
/// [deepLink], gone to on their own).
Future<String> _openResults(
  WidgetTester tester, {
  bool deepLink = false,
  Size size = const Size(428, 926),
}) async {
  await pumpHome(
    tester,
    size: size,
    location: deepLink ? Routes.home : Routes.mistakeBank,
  );
  final id = await _finishedPractice(tester);
  if (deepLink) {
    router(tester).go(Routes.quizResults(id));
  } else {
    unawaited(router(tester).push(Routes.quizResults(id)));
  }
  await tester.pumpAndSettle();
  return id;
}

/// The page alone, for its layout with many questions.
Future<void> _pumpAlone(
  WidgetTester tester,
  List<Question> questions, {
  required Size size,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PracticeResults(
        questions: questions,
        onBack: () {},
        onBackToMistakeBank: () {},
      ),
    ),
  );
}

/// The row titles on screen, top to bottom.
List<(String, String?)> _rows(WidgetTester tester) => tester
    .widgetList<AppInfoRow>(find.byType(AppInfoRow))
    .map((r) => (r.title, r.caption))
    .toList();

/// Picks [option] on the question and checks it.
Future<void> _answer(WidgetTester tester, String option) async {
  await tester.tap(
    find.descendant(
      of: find.byType(QuestionOptions),
      matching: find.text(option),
    ),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(QuestionScreen.checkLabel));
  await tester.tap(find.text(QuestionScreen.checkLabel));
  await tester.pumpAndSettle();
}

Future<void> _continue(WidgetTester tester) async {
  final next = find.text(QuestionScreen.continuePracticeLabel);
  await tester.ensureVisible(next);
  await tester.tap(next);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('PracticeResults (CP12)', () {
    test('words the card and rows', () {
      expect(
        PracticeResults.bodyOf(1),
        'You reviewed one previously missed question. '
        'Keep practicing to master it.',
      );
      expect(
        PracticeResults.bodyOf(3),
        'You reviewed 3 previously missed questions. '
        'Keep practicing to master them.',
      );
      expect(PracticeResults.answerOf(_ram), 'Random Access Memory');
      expect(
        PracticeResults.answerOf(
          const Question(
            id: 'x',
            prompt: 'Name the brain of the computer',
            type: QuestionType.identification,
            options: [' '],
            correctIndex: 0,
          ),
        ),
        'Name the brain of the computer',
        reason: 'no answer to show',
      );
    });

    testWidgets('a practice run ends on CP12, with no score', (tester) async {
      await _openResults(tester);
      expect(find.byType(PracticeResults), findsOneWidget);
      expect(find.text('Mistake practice complete'), findsOneWidget);
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.eyebrow, card.title, card.body, card.icon, card.tone),
        (
          'PRACTICE COMPLETE',
          'Good practice today',
          'You reviewed one previously missed question. '
              'Keep practicing to master it.',
          AppIcons.circleCheck,
          AppStatusTone.sprout,
        ),
      );
      expect(_rows(tester), [
        ('Random Access Memory', 'Reviewed in this session'),
        (
          'Mastery rule',
          'Answer a missed question correctly twice in a row to master it.',
        ),
      ]);
      expect(
        tester
            .widgetList<AppInfoRow>(find.byType(AppInfoRow))
            .every((r) => r.onTap == null),
        isTrue,
      );
      expect(_toBank, findsOneWidget);
      // No score, points, XP or leaderboard (132's parts).
      expect(find.byType(ResultsHero), findsNothing);
      expect(find.text('Nice work!'), findsNothing);
      expect(find.textContaining('XP'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('Back to Mistake Bank returns to the bank under it', (
      tester,
    ) async {
      await _openResults(tester);
      await tester.tap(_toBank);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      expect(find.byType(QuizResultsScreen), findsNothing);
      // The bank is the one the run was started from: Back goes on to Home.
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('Back to Mistake Bank after a deep link opens the bank', (
      tester,
    ) async {
      await _openResults(tester, deepLink: true);
      await tester.tap(_toBank);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      expect(find.byType(MistakeBankScreen), findsOneWidget);
    });

    testWidgets('a bank gone to by a deep link is popped back to', (
      tester,
    ) async {
      await pumpHome(tester);
      router(tester).go(Routes.mistakeBank);
      await tester.pumpAndSettle();
      final id = await _finishedPractice(tester);
      unawaited(router(tester).push(Routes.quizResults(id)));
      await tester.pumpAndSettle();

      await tester.tap(_toBank);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      // It is the same bank: Play is still under it.
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.play);
    });

    testWidgets('Back pops to the bank; a deep link has Play under it', (
      tester,
    ) async {
      await _openResults(tester);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);

      await _openResults(tester, deepLink: true);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.play);
    });

    for (final size in const [Size(360, 640), Size(428, 926)]) {
      testWidgets('ten rows fit at ${size.width.toInt()} with large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpAlone(tester, [
          for (var i = 0; i < 10; i++)
            _ram.copyWith(
              id: 'q$i',
              options: [
                for (final o in _ram.options) '$o, a long answer that wraps',
              ],
            ),
        ], size: size);
        expect(tester.takeException(), isNull);
        expect(find.byType(AppInfoRow), findsWidgets);
        // The button stays pinned on screen.
        final button = tester.getRect(_toBank);
        expect(button.bottom, lessThanOrEqualTo(size.height));
        await tester.scrollUntilVisible(
          find.text(PracticeResults.ruleTitle),
          200,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Mistake practice, from 127 to CP12', () {
    Future<void> practise(WidgetTester tester) async {
      await pumpHome(tester, location: Routes.mistakeBank);
      await tester.tap(find.text(MistakeBankScreen.practiceLabel));
      await tester.pumpAndSettle();
      expect(find.text('Practice question 1'), findsOneWidget);
      expect(find.text('ITE13 · MISSED 3 TIMES'), findsOneWidget);
    }

    Future<int> streakOfRam(WidgetTester tester) async {
      final entries = await tester.runAsync(
        () => container(tester).read(mistakeRepositoryProvider).fetchMistakes(),
      );
      return entries!.firstWhere((e) => e.questionId == _ram.id).correctStreak;
    }

    testWidgets('a right answer (QF5) moves the question towards mastery', (
      tester,
    ) async {
      await practise(tester);
      await _answer(tester, 'Random Access Memory');
      expect(find.text('Correct!'), findsOneWidget);
      expect(find.text('ITE13 · Computer Basics'), findsOneWidget);
      await _continue(tester);

      expect(find.byType(PracticeResults), findsOneWidget);
      expect(find.text('Random Access Memory'), findsOneWidget);
      await tester.tap(_toBank);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      expect(await streakOfRam(tester), 1);
      // One right answer is not mastery yet: the row still waits.
      expect(find.text('ITE13 · Missed 3 times'), findsOneWidget);
      expect(find.text('38 questions'), findsOneWidget);
    });

    testWidgets('a wrong answer (QF6) counts another miss on the bank', (
      tester,
    ) async {
      await practise(tester);
      await _answer(tester, 'Read Access Memory');
      expect(find.text('Not quite'), findsOneWidget);
      // No hearts in practice: the answer is shown at once, no sheet.
      expect(find.textContaining('Correct answer: Random'), findsOneWidget);
      await _continue(tester);

      expect(find.byType(PracticeResults), findsOneWidget);
      await tester.tap(_toBank);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      // The bank loaded again when the run ended.
      expect(find.text('ITE13 · Missed 4 times'), findsOneWidget);
      expect(find.text('ITE13 · Missed 3 times'), findsNothing);
      expect(await streakOfRam(tester), 0);
    });

    testWidgets('two right sessions in a row master the question', (
      tester,
    ) async {
      await practise(tester);
      await _answer(tester, 'Random Access Memory');
      await _continue(tester);
      await tester.tap(_toBank);
      await tester.pumpAndSettle();

      await tester.tap(find.text(MistakeBankScreen.practiceLabel));
      await tester.pumpAndSettle();
      await _answer(tester, 'Random Access Memory');
      await _continue(tester);
      await tester.tap(_toBank);
      await tester.pumpAndSettle();

      expect(await streakOfRam(tester), 2);
      expect(find.text('13 of 38 mastered'), findsOneWidget);
      // Nothing else in the bank can be practised now.
      await tester.tap(find.text(MistakeBankScreen.practiceLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.mistakeBank);
      expect(find.text('Nothing to practise yet'), findsOneWidget);
    });
  });
}
