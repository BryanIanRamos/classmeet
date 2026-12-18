import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/create/application/manual_quiz_controller.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_editor_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_preview_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_saved_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/manual_quiz_field_row.dart';
import 'package:classmeet/features/study/presentation/screens/your_quizzes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

/// CP1's values.
const _design = (
  title: 'Computer Basics Practice',
  prompt: 'Which device is used to enter text?',
  correct: 'Keyboard',
  others: 'Monitor · Printer · Speaker',
);

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey('manual-$key')),
  matching: find.byType(TextField),
);

/// Writes CP1's values into the editor.
Future<void> _fill(
  WidgetTester tester, {
  String title = 'Computer Basics Practice',
  String prompt = 'Which device is used to enter text?',
  String correct = 'Keyboard',
  String others = 'Monitor · Printer · Speaker',
}) async {
  for (final (key, text) in [
    ('title', title),
    ('prompt', prompt),
    ('correct', correct),
    ('others', others),
  ]) {
    await tester.enterText(_field(key), text);
  }
  await tester.pump();
}

AppButton _button(WidgetTester tester, String label) => tester.widget(
  find.byWidgetPredicate((w) => w is AppButton && w.label == label),
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

List<(String, String?)> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<AppInfoRow>(find.byType(AppInfoRow)))
    (row.title, row.caption),
];

ManualQuizController _controller(WidgetTester tester) =>
    container(tester).read(manualQuizControllerProvider.notifier);

void main() {
  setUpAll(loadAppFonts);

  group('parseOtherOptions', () {
    test('splits at commas, middle dots and line breaks, trimmed', () {
      expect(parseOtherOptions(_design.others), [
        'Monitor',
        'Printer',
        'Speaker',
      ]);
      expect(parseOtherOptions(' a, b\nc '), ['a', 'b', 'c']);
    });

    test('drops blanks, repeats and the correct answer; keeps three', () {
      expect(parseOtherOptions(',, a ,A, b'), ['a', 'b']);
      expect(parseOtherOptions('Keyboard, Mouse', correctAnswer: ' keyboard'), [
        'Mouse',
      ]);
      expect(parseOtherOptions('a, b, c, d, e'), ['a', 'b', 'c']);
      expect(parseOtherOptions(''), isEmpty);
    });
  });

  group('ManualQuizState', () {
    test('the draft reads the fields; complete enables saving', () {
      const state = ManualQuizState(
        title: 'T',
        prompt: 'Q?',
        correctAnswer: 'B',
        otherOptionsText: 'A, B, C',
      );
      expect(state.question.filledWrongChoices, ['A', 'C']);
      expect(state.question.options, unorderedEquals(['A', 'B', 'C']));
      expect(state.canSave, isTrue);
      expect(state.copyWith(saving: true).canSave, isFalse);
      expect(state.copyWith(otherOptionsText: 'B').canSave, isFalse);
      expect(const ManualQuizState().canSave, isFalse);
    });
  });

  group('CP1 editor', () {
    testWidgets('the copy, four empty fields, both buttons waiting', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      expect(find.byType(ManualQuizEditorScreen), findsOneWidget);
      for (final text in [
        'Manual quiz editor',
        'CREATE WITHOUT AI',
        'New manual quiz',
        'Write the question, add answer choices, and mark the correct '
            'option.',
        'Quiz title',
        'Question 1 · Multiple choice',
        'Correct answer',
        'Other options',
        ManualQuizEditorScreen.titleHint,
        ManualQuizEditorScreen.promptHint,
        ManualQuizEditorScreen.correctHint,
        ManualQuizEditorScreen.othersHint,
        'Preview quiz',
        'Save draft',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect((card.tone, card.icon), (AppStatusTone.sage, AppIcons.penLine));
      expect(_button(tester, 'Preview quiz').onPressed, isNull);
      expect(_button(tester, 'Save draft').onPressed, isNull);
    });

    testWidgets('geometry at 428 matches the spec, filled or not', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      Future<void> check() async {
        final card = tester.getRect(find.byType(AppStatusCard));
        expect(card.topLeft, const Offset(24, 48 + 18));
        expect(card.size, const Size(380, 126));
        final rows = find.byType(ManualQuizFieldRow);
        var top = card.bottom + 20;
        for (var i = 0; i < 4; i++) {
          final rect = tester.getRect(rows.at(i));
          expect(rect.top, top, reason: 'row $i');
          expect(rect.size, const Size(380, 69), reason: 'row $i');
          top = rect.bottom + 10;
        }
      }

      await check();
      await _fill(tester);
      await check();
    });

    testWidgets('a complete question enables Preview and Save draft', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester, others: '');
      expect(_button(tester, 'Preview quiz').onPressed, isNull);
      await tester.enterText(_field('others'), 'Keyboard');
      await tester.pump();
      expect(
        _button(tester, 'Preview quiz').onPressed,
        isNull,
        reason: 'the correct answer is not another option',
      );
      await tester.enterText(_field('others'), 'Monitor');
      await tester.pump();
      expect(_button(tester, 'Preview quiz').onPressed, isNotNull);
      expect(_button(tester, 'Save draft').onPressed, isNotNull);
    });

    testWidgets('a tap on a row puts the cursor in its field', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await tester.tap(find.text('Correct answer'));
      await tester.pump();
      final field = tester.widget<TextField>(_field('correct'));
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testWidgets('a long question wraps and the row grows', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await tester.enterText(
        _field('prompt'),
        'Which device is used to enter text into a computer, and which one '
        'shows it back to you on the screen as you type?',
      );
      await tester.pump();
      expect(
        tester.getSize(find.byKey(const ValueKey('manual-prompt'))).height,
        greaterThan(69),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Back returns to where it was opened', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('CP2 preview', () {
    testWidgets('Preview shows the question with lettered choices', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Preview quiz');
      expect(location(tester), Routes.manualQuizPreview);
      expect(find.byType(ManualQuizPreviewScreen), findsOneWidget);
      for (final text in [
        'Preview manual quiz',
        'ONE QUESTION · MULTIPLE CHOICE',
        'Computer Basics Practice',
        'Review your question before saving.',
        'Save quiz',
        'Edit question',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(_rows(tester), [
        (
          'Which device is used to enter text?',
          'A. Monitor   B. Printer\nC. Keyboard   D. Speaker',
        ),
        ('Correct answer', 'C. Keyboard'),
      ]);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Preview quiz');
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 106));
      final rows = find.byType(AppInfoRow);
      expect(tester.getRect(rows.at(0)).top, card.bottom + 20);
      expect(tester.getSize(rows.at(0)), const Size(380, 85));
      expect(
        tester.getRect(rows.at(1)).top,
        tester.getRect(rows.at(0)).bottom + 10,
      );
      expect(tester.getSize(rows.at(1)), const Size(380, 69));
    });

    test('choices: two a line, lettered', () {
      expect(
        ManualQuizPreviewScreen.choicesOf(['No', 'Yes']),
        'A. No   B. Yes',
      );
      expect(
        ManualQuizPreviewScreen.choicesOf(['a', 'b', 'c']),
        'A. a   B. b\nC. c',
      );
      expect(ManualQuizPreviewScreen.letterOf(3), 'D');
    });

    testWidgets('Edit question returns to the editor as it was', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Preview quiz');
      await _tap(tester, 'Edit question');
      expect(location(tester), Routes.manualQuiz);
      expect(find.text(_design.prompt), findsOneWidget);
      await tester.enterText(_field('correct'), 'Mouse');
      await _tap(tester, 'Preview quiz');
      expect(find.text('C. Mouse'), findsOneWidget);
      // Back on the bar goes to the editor too.
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.manualQuiz);
    });

    testWidgets('opened with nothing written: nothing to preview', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuizPreview);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(ManualQuizPreviewScreen.emptyTitle), findsOneWidget);
      await _tap(tester, 'Edit question');
      expect(location(tester), Routes.manualQuiz);
      expect(find.byType(ManualQuizEditorScreen), findsOneWidget);
    });
  });

  group('saving (CP3)', () {
    testWidgets('Save quiz saves it and shows Quiz saved', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Preview quiz');
      await _tap(tester, 'Save quiz');
      expect(location(tester), Routes.manualQuizSaved('manual-1'));
      expect(find.byType(ManualQuizSavedScreen), findsOneWidget);
      for (final text in [
        'Manual quiz saved',
        'MY MATERIALS',
        'Quiz saved',
        'Computer Basics Practice is saved to your materials.',
        'Open quizzes',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.tone, card.icon),
        (AppStatusTone.sprout, AppIcons.circleCheck),
      );
      expect(_rows(tester), [
        ('Computer Basics Practice', 'Manual quiz · 1 question'),
      ]);
      final rect = tester.getRect(find.byType(AppStatusCard));
      expect(rect.size, const Size(380, 106));
      expect(tester.getSize(find.byType(AppInfoRow)), const Size(380, 69));
    });

    testWidgets('Open quizzes lists the new quiz first in Your quizzes', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Save draft');
      expect(location(tester), Routes.manualQuizSaved('manual-1'));
      await _tap(tester, 'Open quizzes');
      expect(location(tester), Routes.studyQuizzes);
      expect(find.byType(YourQuizzesScreen), findsOneWidget);
      expect(_rows(tester).first, (
        'Computer Basics Practice',
        'Manual quiz · 1 question',
      ));
    });

    testWidgets('Back and the system back go to Your quizzes', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Save draft');
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyQuizzes);

      router(tester).go(Routes.manualQuizSaved('manual-1'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.studyQuizzes);
    });

    testWidgets('a failed save says so on the editor; an edit clears it', (
      tester,
    ) async {
      await pumpHome(tester, config: errorConfig, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Save draft');
      expect(location(tester), Routes.manualQuiz);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(ManualQuizEditorScreen.saveFailedTitle), findsOneWidget);
      expect(_button(tester, 'Save draft').onPressed, isNotNull);
      await tester.enterText(_field('title'), 'Computer Basics');
      await tester.pump();
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('a failed save says so on the preview too', (tester) async {
      await pumpHome(tester, config: errorConfig, location: Routes.manualQuiz);
      await _fill(tester);
      await _tap(tester, 'Preview quiz');
      await _tap(tester, 'Save quiz');
      expect(location(tester), Routes.manualQuizPreview);
      expect(find.text(ManualQuizEditorScreen.saveFailedTitle), findsOneWidget);
      expect(_button(tester, 'Save quiz').onPressed, isNotNull);
    });

    testWidgets('a save waits: one tap saves once', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fill(tester);
      final first = _controller(tester).save();
      expect(container(tester).read(manualQuizControllerProvider).saving, true);
      expect(await _controller(tester).save(), isNull);
      expect((await first)!.id, 'manual-1');
    });

    testWidgets('the saved page retries a failed load', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: Routes.manualQuizSaved('manual-9'),
        overrides: [
          createdQuizProvider.overrideWith((ref, id) async {
            if (++calls == 1) throw Exception('offline');
            return Quiz(
              id: id,
              title: 'Computer Basics Practice',
              classCode: '',
              questionCount: 1,
              difficulty: Difficulty.mixed,
              isManual: true,
            );
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, 'Try again');
      expect(find.text('Quiz saved'), findsOneWidget);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('the three pages fit ${size.width.round()} wide, large '
          'text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: Routes.manualQuiz);
        expect(tester.takeException(), isNull, reason: 'editor, empty');
        await _fill(
          tester,
          title: 'Introduction to Computing: Week 12 Final Revision Practice',
        );
        expect(tester.takeException(), isNull, reason: 'editor, filled');
        await _tap(tester, 'Preview quiz');
        expect(tester.takeException(), isNull, reason: 'preview');
        await _tap(tester, 'Save quiz');
        expect(find.byType(ManualQuizSavedScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'saved');
      });
    }

    testWidgets('the editor rides above the keyboard', (tester) async {
      await pumpHome(
        tester,
        size: const Size(360, 640),
        location: Routes.manualQuiz,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final button = tester.getRect(find.text('Save draft'));
      expect(button.bottom, lessThanOrEqualTo(640 - 300));
      expect(tester.takeException(), isNull);
    });
  });
}
