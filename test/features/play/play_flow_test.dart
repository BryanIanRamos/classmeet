import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_feedback_card.dart';
import 'package:classmeet/core/widgets/navigation/app_navbar_top.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/presentation/screens/mistake_bank_screen.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_row.dart';
import 'package:classmeet/features/play/presentation/widgets/wrong_answer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

/// The Play loop on the real fakes, screen to screen (Play review, 8.10): the
/// hub, the setup, a whole run, the results, the Mistake Bank and back to the
/// tab. The screens' own tests cover each screen; this one checks that they
/// hand over to each other with the data the run produced.
void main() {
  Finder button(String label) => find.widgetWithText(AppButton, label);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// The sample question on screen, found by its prompt.
  Question questionOnScreen() => sampleIntroComputingQuestions.firstWhere(
    (q) => find.text(q.prompt).evaluate().isNotEmpty,
  );

  testWidgets('a whole run from the Play tab: hub, setup, the questions with '
      'one miss revealed, results, Mistake Bank, Done', (tester) async {
    await pumpHome(tester);
    router(tester).go(Routes.play);
    await tester.pumpAndSettle();
    expect(find.byType(PlayHubScreen), findsOneWidget);

    // The banner's quiz: "Play now" opens its setup (123).
    await tap(tester, find.text('Play now'));
    expect(location(tester), Routes.quizSetup(sampleQuizId));

    // Standard in multiple choice (D-37): the 15 questions that are not
    // true or false statements, as written and in the quiz's order.
    await tap(
      tester,
      find.byKey(QuizSetupScreen.formatKey(QuizFormat.multipleChoice)),
    );

    // Starting replaces the setup with the run (124).
    await tap(tester, button('Start playing'));
    expect(find.byType(QuestionScreen), findsOneWidget);
    final run = location(tester);
    expect(run, startsWith('/play/run/'));
    final attemptId = run.split('/').last;
    expect(find.text('Question 1 of 15'), findsOneWidget);

    // Question 1: a wrong pick, the wrong-answer sheet (129), then the reveal
    // (126) with the class discussion under it.
    final first = questionOnScreen();
    final wrong = first.options.firstWhere(
      (o) => o != first.options[first.correctIndex],
    );
    await tap(tester, find.widgetWithText(AppAnswerOption, wrong));
    await tap(tester, button(QuestionScreen.checkLabel));
    expect(find.text(WrongAnswerSheet.title), findsOneWidget);
    await tap(tester, button(WrongAnswerSheet.revealLabel));
    expect(find.text(WrongAnswerSheet.title), findsNothing);
    final revealed = tester.widget<AppFeedbackCard>(
      find.byType(AppFeedbackCard),
    );
    expect(revealed.correct, isFalse);
    expect(find.textContaining('Class discussion'), findsWidgets);
    await tap(tester, button(QuestionScreen.nextLabel));

    // Questions 2 to 15, each answered right (125).
    for (var number = 2; number <= 15; number++) {
      expect(find.text('Question $number of 15'), findsOneWidget);
      final question = questionOnScreen();
      await tap(
        tester,
        find.widgetWithText(
          AppAnswerOption,
          question.options[question.correctIndex],
        ),
      );
      await tap(tester, button(QuestionScreen.checkLabel));
      final card = tester.widget<AppFeedbackCard>(find.byType(AppFeedbackCard));
      expect(card.correct, isTrue, reason: 'question $number');
      await tap(
        tester,
        button(
          number == 15 ? QuestionScreen.finishLabel : QuestionScreen.nextLabel,
        ),
      );
    }

    // The results (132) replace the run: 14 of 15, against the seeded 16 of
    // 20 (80 %) of the attempt before it.
    expect(find.byType(QuizResultsScreen), findsOneWidget);
    expect(location(tester), Routes.quizResults(attemptId));
    expect(find.text('14/15 · 93%'), findsOneWidget);
    expect(find.text('16/20 · 80%'), findsOneWidget);
    expect(
      find.textContaining('+13 percentage points since last time'),
      findsOneWidget,
    );

    // "Review missed" opens the Mistake Bank (127), which holds the question
    // the run missed.
    await tap(tester, button('Review missed'));
    expect(find.byType(MistakeBankScreen), findsOneWidget);
    expect(location(tester), Routes.mistakeBank);
    final missed = find.widgetWithText(MistakeRow, first.prompt);
    await tester.scrollUntilVisible(
      missed,
      200,
      scrollable: find
          .descendant(
            of: find.byType(MistakeBankScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(missed, findsOneWidget);

    // Back to the results, and Done to the Play tab.
    await tap(
      tester,
      find
          .descendant(
            of: find.byType(AppNavbarTop),
            matching: find.byIcon(AppIcons.chevronLeft).hitTestable(),
          )
          .first,
    );
    expect(find.byType(QuizResultsScreen), findsOneWidget);
    await tap(tester, button('Done'));
    expect(location(tester), Routes.play);
    expect(find.byType(PlayHubScreen), findsOneWidget);
  });
}
