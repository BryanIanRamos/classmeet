import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/features/create/presentation/screens/not_enough_talons_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_generating_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/quiz_summary_table.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_wizard_helpers.dart';

AppButton _continue(WidgetTester tester) =>
    tester.widget<AppButton>(find.byKey(const ValueKey('step-primary')));

Map<String, String> _rows(WidgetTester tester) => {
  for (final (label, value)
      in tester.widget<QuizSummaryTable>(find.byType(QuizSummaryTable)).rows)
    label: value,
};

void main() {
  group('QuizPreviewScreen (116)', () {
    testWidgets('shows the choices and the cost', (tester) async {
      await pumpWizard(tester, Routes.quizPreview);
      expect(find.text('Preview'), findsOneWidget);
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(find.text('Ready to generate?'), findsOneWidget);
      expect(_rows(tester), {
        'Source': 'Week 1: Computer Basics',
        'Quiz title': 'Week 1: Computer Basics Quiz',
        'Questions': '10',
        'Difficulty': 'Mixed',
        'Type': 'Multiple choice, Fill-in-the-Blanks',
        'Explanations': 'On',
        'Shuffle': 'On',
      });
      expect(find.text('Total cost'), findsOneWidget);
      expect(find.text('2 Talon credits'), findsOneWidget);
    });

    testWidgets('follows the draft', (tester) async {
      await pumpWizard(tester, Routes.quizPreview);
      draftController(tester)
        ..selectSource('week-2')
        ..setTitle('Midterm drill')
        ..setQuestionCount(20)
        ..setDifficulty(Difficulty.hard)
        ..toggleType(QuestionType.trueOrFalse)
        ..setShowExplanations(false)
        ..setShuffle(false);
      await tester.pumpAndSettle();
      expect(_rows(tester), {
        'Source': 'Week 2: Number Systems',
        'Quiz title': 'Midterm drill',
        'Questions': '20',
        'Difficulty': 'Hard',
        'Type': 'Multiple choice, True or false, Fill-in-the-Blanks',
        'Explanations': 'Off',
        'Shuffle': 'Off',
      });
    });

    testWidgets('the table rows are 37 tall, 36 the last', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: [
                QuizSummaryTable(
                  rows: [for (var i = 0; i < 7; i++) ('A', '$i')],
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(QuizSummaryTable)).height, 268);
    });

    testWidgets('Edit setup goes back to step 2', (tester) async {
      await pumpWizard(tester, Routes.quizCustomize);
      router(tester).push(Routes.quizPreview).ignore();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit setup'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizCustomize);
    });

    testWidgets('Edit setup opens step 2 when nothing is under it', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizPreview);
      router(tester).go(Routes.quizPreview);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit setup'));
      await tester.pumpAndSettle();
      expect(
        location(tester),
        anyOf(Routes.quizCustomize, Routes.create),
        reason: 'the Create screen is under a deep-linked step',
      );
    });

    testWidgets('too few talons: Continue opens Not enough Talons', (
      tester,
    ) async {
      await pumpWizard(
        tester,
        Routes.quizPreview,
        overrides: [
          walletProvider.overrideWith((ref) async => const Wallet(talons: 1)),
        ],
      );
      expect(_continue(tester).onPressed, isNotNull);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizShort);
      expect(find.byType(NotEnoughTalonsScreen), findsOneWidget);
      expect(find.byType(QuizGeneratingScreen), findsNothing);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizPreview);
    });

    testWidgets('exactly enough talons is enough', (tester) async {
      await pumpWizard(
        tester,
        Routes.quizPreview,
        overrides: [
          walletProvider.overrideWith((ref) async => const Wallet(talons: 2)),
        ],
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      // Made at once on the instant fakes: 117 moves on to PP5.
      expect(location(tester), startsWith('/create/quiz/review/'));
    });

    testWidgets('failed and empty reviewers keep Continue off', (tester) async {
      await pumpWizard(tester, Routes.quizPreview, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);
    });

    testWidgets('no reviewers', (tester) async {
      await pumpWizard(tester, Routes.quizPreview, config: emptyConfig);
      expect(find.text('No reviewers yet'), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);
    });

    testWidgets('long values wrap, nothing overflows at 360', (tester) async {
      await pumpWizard(tester, Routes.quizPreview, size: const Size(360, 640));
      draftController(tester)
        ..setTitle(
          'A very long quiz title that a student might type for a whole term',
        )
        ..toggleType(QuestionType.trueOrFalse)
        ..toggleType(QuestionType.identification);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
