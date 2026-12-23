import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_customize_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/quiz_option_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_wizard_helpers.dart';

/// Tall enough for the whole step (the frame is 1194).
const _tall = Size(428, 1400);

String _title(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

bool _chip(WidgetTester tester, String label) =>
    tester.widget<AppChip>(find.widgetWithText(AppChip, label)).selected;

bool _type(WidgetTester tester, QuestionType type) => tester
    .widget<QuizOptionCard>(find.byKey(ValueKey('quiz-type-${type.name}')))
    .selected;

void main() {
  group('QuizCustomizeScreen (115)', () {
    testWidgets('shows the defaults', (tester) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      for (final copy in [
        'Create quiz',
        'Step 2 of 3',
        'Customize your quiz',
        'Set up your practice questions.',
        'Quiz title:',
        'Number of questions',
        'Difficulty',
        'Question types',
        'Quiz preferences',
        'Show explanations',
        'Review answers after submitting',
        'Shuffle questions',
        'Change the question order each attempt',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(_title(tester), 'Week 1: Computer Basics Quiz');
      expect(_chip(tester, '10'), isTrue);
      expect(_chip(tester, '20'), isFalse);
      expect(_chip(tester, 'Mixed'), isTrue);
      expect(_type(tester, QuestionType.multipleChoice), isTrue);
      expect(_type(tester, QuestionType.trueOrFalse), isFalse);
      expect(_type(tester, QuestionType.fillInTheBlanks), isTrue);
      expect(_type(tester, QuestionType.identification), isFalse);
      for (final toggle in tester.widgetList<AppToggle>(
        find.byType(AppToggle),
      )) {
        expect(toggle.value, isTrue);
      }
    });

    testWidgets('every control changes the draft', (tester) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      await tester.tap(find.text('20'));
      await tester.tap(find.text('Hard'));
      await tester.tap(find.text('True or false'));
      await tester.tap(find.text('Multiple choice'));
      await tester.tap(find.byType(AppToggle).at(0));
      await tester.pumpAndSettle();
      final setup = draftOf(tester).setup;
      expect(setup.questionCount, 20);
      expect(setup.difficulty, Difficulty.hard);
      expect(setup.questionTypes, {
        QuestionType.trueOrFalse,
        QuestionType.fillInTheBlanks,
      });
      expect(setup.showExplanations, isFalse);
      expect(setup.shuffle, isTrue);
      expect(_chip(tester, '20'), isTrue);
      expect(_chip(tester, '10'), isFalse);
      expect(_type(tester, QuestionType.multipleChoice), isFalse);
    });

    testWidgets('the last question type stays chosen', (tester) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      await tester.tap(find.text('Multiple choice'));
      await tester.tap(find.text('Fill-in-the-Blanks'));
      await tester.pumpAndSettle();
      expect(_type(tester, QuestionType.fillInTheBlanks), isTrue);
    });

    testWidgets('a typed title is kept and goes to the preview', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      await tester.enterText(find.byType(AppTextField), 'Midterm drill');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizPreview);
      expect(find.text('Midterm drill'), findsOneWidget);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(_title(tester), 'Midterm drill');
    });

    testWidgets('a title left blank goes back to the default', (tester) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      await tester.enterText(find.byType(AppTextField), '   ');
      await tester.pump();
      expect(_title(tester), '   ', reason: 'still typing');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(_title(tester), 'Week 1: Computer Basics Quiz');
    });

    testWidgets('the title follows another source until it is edited', (
      tester,
    ) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      draftController(tester).selectSource('week-2');
      await tester.pumpAndSettle();
      expect(_title(tester), 'Week 2: Number Systems Quiz');

      await tester.enterText(find.byType(AppTextField), 'Mine');
      FocusManager.instance.primaryFocus?.unfocus();
      draftController(tester).selectSource('week-3');
      await tester.pumpAndSettle();
      expect(_title(tester), 'Mine');
    });

    testWidgets('a title is cut at its longest length', (tester) async {
      await pumpWizard(tester, Routes.quizCustomize, size: _tall);
      await tester.enterText(find.byType(AppTextField), 'x' * 200);
      await tester.pump();
      expect(
        draftOf(tester).setup.title.length,
        QuizCustomizeScreen.maxTitleLength,
      );
    });

    testWidgets('works without reviewers: an empty title field', (
      tester,
    ) async {
      await pumpWizard(
        tester,
        Routes.quizCustomize,
        size: _tall,
        config: emptyConfig,
      );
      expect(_title(tester), '');
      expect(tester.takeException(), isNull);
    });

    for (final size in wizardSizes) {
      testWidgets('no overflow at $size', (tester) async {
        await pumpWizard(tester, Routes.quizCustomize, size: size);
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
