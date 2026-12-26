import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_dropdown.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/manual_quiz_controller.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/presentation/screens/manual_question_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_editor_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_preview_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_saved_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/code_entry_field.dart';
import 'package:classmeet/features/create/presentation/widgets/manual_question_actions_sheet.dart';
import 'package:classmeet/features/create/presentation/widgets/manual_question_tile.dart';
import 'package:classmeet/features/create/presentation/widgets/manual_quiz_field_row.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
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
  wrong: ['Monitor', 'Printer', 'Speaker'],
);

Finder _in(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

Finder get _title => _in(const ValueKey('manual-title'));

AppButton _button(WidgetTester tester, String label) => tester.widget(
  find.byWidgetPredicate((w) => w is AppButton && w.label == label),
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

List<(String, String?)> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<AppInfoRow>(find.byType(AppInfoRow)))
    (row.title, row.caption),
];

List<String> _tiles(WidgetTester tester) => [
  for (final tile in tester.widgetList<ManualQuestionTile>(
    find.byType(ManualQuestionTile),
  ))
    ManualQuestionTile.titleOf(tile.number, tile.question),
];

ManualQuizController _controller(WidgetTester tester, [String? quizId]) =>
    container(tester).read(manualQuizControllerProvider(quizId).notifier);

/// On the question page: picks [type] and writes the fields it has.
Future<void> _write(
  WidgetTester tester, {
  QuestionType type = QuestionType.multipleChoice,
  required String prompt,
  String answer = '',
  List<String> wrong = const [],
  bool? isTrue,
}) async {
  await _tapKey(tester, ValueKey(type));
  await _enter(tester, _in(ManualQuestionScreen.promptKey), prompt);
  if (answer.isNotEmpty) {
    await _enter(tester, _in(ManualQuestionScreen.answerKey), answer);
  }
  for (final (i, text) in wrong.indexed) {
    await _enter(tester, _in(ManualQuestionScreen.wrongKeyOf(i)), text);
  }
  if (isTrue != null) {
    await _tapKey(tester, ValueKey('manual-question-$isTrue'));
  }
}

/// "Add question", [_write] it, "Done".
Future<void> _add(
  WidgetTester tester, {
  QuestionType type = QuestionType.multipleChoice,
  required String prompt,
  String answer = '',
  List<String> wrong = const [],
  bool? isTrue,
}) async {
  await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
  await _write(
    tester,
    type: type,
    prompt: prompt,
    answer: answer,
    wrong: wrong,
    isTrue: isTrue,
  );
  await _tap(tester, ManualQuestionScreen.doneLabel);
}

/// CP1's quiz: its title and its one question.
Future<void> _fill(
  WidgetTester tester, {
  String title = 'Computer Basics Practice',
}) async {
  await _enter(tester, _title, title);
  await _add(
    tester,
    prompt: _design.prompt,
    answer: _design.correct,
    wrong: _design.wrong,
  );
}

/// CP1's quiz and two more questions of other types.
Future<void> _fillMixed(WidgetTester tester) async {
  await _fill(tester);
  await _add(
    tester,
    type: QuestionType.trueOrFalse,
    prompt: 'RAM keeps data when the power is off.',
    isTrue: false,
  );
  await _add(
    tester,
    type: QuestionType.identification,
    prompt: 'The brain of the computer',
    answer: 'CPU',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('ManualQuizState', () {
    const q = ManualQuestion(prompt: 'Q?', answer: 'B', wrongChoices: ['A']);

    test('saving needs a title and only playable questions', () {
      const state = ManualQuizState(title: 'T', questions: [q]);
      expect(state.canSave, isTrue);
      expect(state.copyWith(saving: true).canSave, isFalse);
      expect(state.copyWith(title: ' ').canSave, isFalse);
      expect(
        state.copyWith(questions: [q, const ManualQuestion()]).canSave,
        isFalse,
      );
      expect(const ManualQuizState().canSave, isFalse);
    });

    test('a full quiz takes no more questions', () {
      final full = ManualQuizState(
        questions: List.filled(ManualQuizDraft.maxQuestions, q),
      );
      expect(full.canAddQuestion, isFalse);
      expect(const ManualQuizState().canAddQuestion, isTrue);
    });
  });

  group('CP1 editor', () {
    testWidgets('the copy, the title field, no questions yet, both buttons '
        'ready', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      expect(find.byType(ManualQuizEditorScreen), findsOneWidget);
      for (final text in [
        'Manual quiz editor',
        'CREATE WITHOUT AI',
        'New manual quiz',
        'Write the question, add answer choices, and mark the correct '
            'option.',
        'Quiz title',
        ManualQuizEditorScreen.titleHint,
        ManualQuizEditorScreen.noQuestionsTitle,
        'Add question',
        'Preview quiz',
        'Save draft',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect((card.tone, card.icon), (AppStatusTone.sage, AppIcons.penLine));
      // They say what is missing when tapped (INC-116).
      expect(_button(tester, 'Preview quiz').onPressed, isNotNull);
      expect(_button(tester, 'Save draft').onPressed, isNotNull);
      expect(find.text(ManualQuizEditorScreen.unfinishedNote), findsNothing);
      expect(find.text(ManualQuizEditorScreen.titleMissing), findsNothing);
    });

    testWidgets('Preview or Save with things missing marks them and goes to '
        'the first (INC-116)', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _tap(tester, 'Preview quiz');
      expect(location(tester), Routes.manualQuiz);
      expect(find.text(ManualQuizEditorScreen.titleMissing), findsOneWidget);
      expect(
        find.text(ManualQuizEditorScreen.questionsMissing),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(_title).focusNode!.hasFocus, isTrue);

      await _enter(tester, _title, _design.title);
      expect(find.text(ManualQuizEditorScreen.titleMissing), findsNothing);
      // A question with only its prompt is not finished.
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _enter(tester, _in(ManualQuestionScreen.promptKey), _design.prompt);
      await _tap(tester, 'Done');
      expect(find.text(ManualQuizEditorScreen.questionsMissing), findsNothing);
      // Marks stay on once shown, so the unfinished question is marked.
      final tile = find.byType(ManualQuestionTile);
      expect(tester.widget<ManualQuestionTile>(tile).marked, isTrue);
      await _tap(tester, 'Save draft');
      expect(location(tester), Routes.manualQuiz);
      expect(tester.widget<ManualQuestionTile>(tile).marked, isTrue);
      final note = tester.widget<Text>(
        find.text(ManualQuizEditorScreen.unfinishedNote),
      );
      expect(note.style!.color, AppColors.ember700);
    });

    testWidgets('geometry at 428: the card, then the title row', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 126));
      final row = tester.getRect(find.byType(ManualQuizFieldRow));
      expect(row.top, card.bottom + 20);
      expect(row.size, const Size(380, 69));
    });

    testWidgets('Add question opens it; Done lists it with its answer', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      expect(location(tester), Routes.manualQuestion(1));
      expect(find.byType(ManualQuestionScreen), findsOneWidget);
      for (final text in [
        'QUESTION 1 OF 1',
        'Question type',
        'Question',
        'Correct answer',
        'Wrong choice 1',
        'Wrong choice 2 (optional)',
        'Wrong choice 3 (optional)',
        'Explanation (optional)',
        'Done',
        'Remove question',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The card names the type; so does its chip.
      expect(find.text('Multiple choice'), findsNWidgets(2));
      await _write(
        tester,
        prompt: _design.prompt,
        answer: _design.correct,
        wrong: _design.wrong,
      );
      await _tap(tester, 'Done');
      expect(location(tester), Routes.manualQuiz);
      expect(_tiles(tester), ['Question 1 · Multiple choice']);
      expect(find.text(_design.prompt), findsOneWidget);
      expect(find.text('Answer: Keyboard · 3 wrong choices'), findsOneWidget);
      expect(find.text(ManualQuizEditorScreen.unfinishedNote), findsOneWidget);
      await _enter(tester, _title, _design.title);
      expect(find.text(ManualQuizEditorScreen.unfinishedNote), findsNothing);
      await _tap(tester, 'Preview quiz');
      expect(find.byType(ManualQuizPreviewScreen), findsOneWidget);
    });

    testWidgets('a question left blank is dropped; one started stays with '
        'what it misses', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _tap(tester, 'Done');
      expect(_tiles(tester), isEmpty);
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(_tiles(tester), isEmpty, reason: 'Back drops it too');

      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _write(tester, prompt: 'Half done');
      expect(find.text('Add the correct answer'), findsOneWidget);
      await _tap(tester, 'Done');
      expect(_tiles(tester), ['Question 1 · Multiple choice']);
      expect(find.text('Add the correct answer'), findsOneWidget);
    });

    testWidgets('a new question takes the last one\'s type', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _add(
        tester,
        type: QuestionType.trueOrFalse,
        prompt: 'RAM keeps data when the power is off.',
        isTrue: false,
      );
      expect(find.text('Answer: False'), findsOneWidget);
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      expect(find.text('QUESTION 2 OF 2'), findsOneWidget);
      expect(find.text('Statement'), findsOneWidget);
      expect(
        find.text(
          'Write a statement, then mark whether it is true or '
          'false.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('identification and fill in the blank type their answer', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _write(
        tester,
        type: QuestionType.identification,
        prompt: 'The brain of the computer',
        answer: 'a' * 41,
      );
      expect(find.text('Keep the answer to 40 characters'), findsOneWidget);
      await _enter(tester, _in(ManualQuestionScreen.answerKey), 'CPU');
      expect(find.text('Keep the answer to 40 characters'), findsNothing);

      await _tapKey(tester, const ValueKey(QuestionType.fillInTheBlanks));
      expect(find.text('Sentence'), findsOneWidget);
      expect(find.text('Missing word'), findsOneWidget);
      await _enter(tester, _in(ManualQuestionScreen.promptKey), 'Binary uses');
      expect(find.text('Mark the blank with ____'), findsOneWidget);
      await _tap(tester, 'Insert blank');
      final field = tester.widget<TextField>(
        _in(ManualQuestionScreen.promptKey),
      );
      expect(field.controller!.text, 'Binary uses ____');
      expect(find.text('Mark the blank with ____'), findsNothing);
      await _tap(tester, 'Done');
      expect(_tiles(tester), ['Question 1 · Fill-in-the-Blanks']);
      expect(find.text('Answer: CPU'), findsOneWidget);
    });

    testWidgets('more moves a question up or down, or removes it', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fillMixed(tester);
      expect(_tiles(tester), [
        'Question 1 · Multiple choice',
        'Question 2 · True or false',
        'Question 3 · Identification',
      ]);

      await tester.tap(
        find.bySemanticsLabel(ManualQuestionTile.moreLabelOf(1)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ManualQuestionActionsSheet), findsOneWidget);
      expect(find.text('Move up'), findsNothing, reason: 'the first');
      await _tap(tester, 'Move down');
      expect(_tiles(tester), [
        'Question 1 · True or false',
        'Question 2 · Multiple choice',
        'Question 3 · Identification',
      ]);

      await tester.ensureVisible(find.byType(ManualQuestionTile).last);
      await tester.tap(
        find.bySemanticsLabel(ManualQuestionTile.moreLabelOf(3)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Move down'), findsNothing, reason: 'the last');
      await _tap(tester, 'Move up');
      expect(_tiles(tester).last, 'Question 3 · Multiple choice');

      await tester.tap(
        find.bySemanticsLabel(ManualQuestionTile.moreLabelOf(1)),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'Remove question');
      expect(_tiles(tester), [
        'Question 1 · Identification',
        'Question 2 · Multiple choice',
      ]);
    });

    testWidgets('Remove question on its page removes it', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fillMixed(tester);
      await tester.tap(find.text('RAM keeps data when the power is off.'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.manualQuestion(2));
      expect(find.text('QUESTION 2 OF 3'), findsOneWidget);
      await _tap(tester, 'Remove question');
      expect(location(tester), Routes.manualQuiz);
      expect(_tiles(tester), [
        'Question 1 · Multiple choice',
        'Question 2 · Identification',
      ]);
    });

    testWidgets('a full quiz offers no more questions', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      for (var i = 0; i < ManualQuizDraft.maxQuestions; i++) {
        _controller(tester).addQuestion();
      }
      await tester.pump();
      expect(_controller(tester).addQuestion(), isNull);
      expect(
        tester
            .widget<AppButton>(
              find.byKey(ManualQuizEditorScreen.addQuestionKey),
            )
            .onPressed,
        isNull,
      );
      expect(find.text(ManualQuizEditorScreen.fullNote), findsOneWidget);
    });

    testWidgets('a question page with no question says so', (tester) async {
      await pumpHome(tester, location: Routes.manualQuestion(4));
      expect(find.text(ManualQuestionScreen.missingTitle), findsOneWidget);
      await _tap(tester, ManualQuestionScreen.backLabel);
      expect(location(tester), Routes.manualQuiz);
    });

    testWidgets('a tap on the title row puts the cursor in its field', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await tester.tap(find.text('Quiz title'));
      await tester.pump();
      expect(tester.widget<TextField>(_title).focusNode!.hasFocus, isTrue);
    });

    testWidgets('Back returns to where it was opened', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('CP2 preview', () {
    testWidgets('one question shows as drawn, with lettered choices', (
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

    testWidgets('more questions are numbered, each with its answer', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fillMixed(tester);
      await _tap(tester, 'Preview quiz');
      for (final text in [
        '3 QUESTIONS · MIXED TYPES',
        'Review your questions before saving.',
        'Edit questions',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(_rows(tester), [
        (
          '1. Which device is used to enter text?',
          'A. Monitor   B. Printer\nC. Keyboard   D. Speaker\n'
              'Answer: C. Keyboard',
        ),
        (
          '2. RAM keeps data when the power is off.',
          'True or false\nAnswer: False',
        ),
        ('3. The brain of the computer', 'Identification\nAnswer: CPU'),
      ]);
    });

    test('eyebrow and choices', () {
      const tf = ManualQuestion(type: QuestionType.trueOrFalse, prompt: 'S');
      expect(
        ManualQuizPreviewScreen.eyebrowOf(
          const ManualQuizDraft(questions: [tf, tf]),
        ),
        '2 QUESTIONS · TRUE OR FALSE',
      );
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
      await tester.tap(find.text(_design.prompt));
      await tester.pumpAndSettle();
      await _enter(tester, _in(ManualQuestionScreen.answerKey), 'Mouse');
      await _tap(tester, 'Done');
      await _tap(tester, 'Preview quiz');
      expect(find.textContaining('Mouse'), findsWidgets);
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
      await _fillMixed(tester);
      await _tap(tester, 'Save draft');
      expect(location(tester), Routes.manualQuizSaved('manual-1'));
      await _tap(tester, 'Open quizzes');
      expect(location(tester), Routes.studyQuizzes);
      expect(find.byType(YourQuizzesScreen), findsOneWidget);
      expect(_rows(tester).first, (
        'Computer Basics Practice',
        'Manual quiz · 3 questions',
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
      await _enter(tester, _title, 'Computer Basics');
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
      expect(
        container(
          tester,
        ).read(manualQuizControllerProvider(null)).value!.saving,
        isTrue,
      );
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

  group('Edit quiz (D-41)', () {
    testWidgets('the setup of a manual quiz edits it in place', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _fillMixed(tester);
      await _tap(tester, 'Save draft');
      router(tester).go(Routes.quizSetup('manual-1'));
      await tester.pumpAndSettle();
      expect(find.byType(QuizSetupScreen), findsOneWidget);

      await _tapKey(tester, QuizSetupScreen.editKey);
      expect(location(tester), Routes.manualQuizEdit('manual-1'));
      expect(find.text('Edit quiz'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(
        tester.widget<TextField>(_title).controller!.text,
        'Computer Basics Practice',
      );
      expect(_tiles(tester), [
        'Question 1 · Multiple choice',
        'Question 2 · True or false',
        'Question 3 · Identification',
      ]);
      expect(find.text('Answer: Keyboard · 3 wrong choices'), findsOneWidget);
      expect(find.text('Answer: False'), findsOneWidget);

      await tester.tap(find.text('The brain of the computer'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.manualQuestion(3, quizId: 'manual-1'));
      await _tap(tester, 'Remove question');
      await _enter(tester, _title, 'Computer Basics Review');
      await _tap(tester, 'Preview quiz');
      expect(location(tester), Routes.manualQuizPreviewOf('manual-1'));
      await _tap(tester, 'Save quiz');
      expect(location(tester), Routes.manualQuizSaved('manual-1'));
      expect(_rows(tester), [
        ('Computer Basics Review', 'Manual quiz · 2 questions'),
      ]);
      await _tap(tester, 'Open quizzes');
      expect(_rows(tester).where((r) => r.$1.startsWith('Computer Basics')), [
        ('Computer Basics Review', 'Manual quiz · 2 questions'),
      ]);
    });

    testWidgets('only a manual quiz has Edit quiz', (tester) async {
      await pumpHome(tester, location: Routes.quizSetup('intro-computing'));
      expect(find.byType(QuizSetupScreen), findsOneWidget);
      expect(find.byKey(QuizSetupScreen.editKey), findsNothing);
    });

    testWidgets('a quiz made another way opens with its questions', (
      tester,
    ) async {
      await pumpHome(
        tester,
        location: Routes.manualQuizEdit('intro-computing'),
      );
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text(ManualQuizEditorScreen.editHeading), findsOneWidget);
      expect(find.byType(ManualQuestionTile), findsWidgets);
    });

    testWidgets('an unknown quiz fails to load', (tester) async {
      await pumpHome(tester, location: Routes.manualQuizEdit('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(ManualQuizFieldRow), findsNothing);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('the pages fit ${size.width.round()} wide, large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: Routes.manualQuiz);
        expect(tester.takeException(), isNull, reason: 'editor, empty');
        await _fill(
          tester,
          title: 'Introduction to Computing: Week 12 Final Revision Practice',
        );
        expect(tester.takeException(), isNull, reason: 'editor, filled');
        await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
        for (final type in QuestionType.values) {
          await _tapKey(tester, ValueKey(type));
          expect(tester.takeException(), isNull, reason: type.label);
        }
        await _write(
          tester,
          type: QuestionType.fillInTheBlanks,
          prompt: 'Binary uses the digits 0 and ____ when it counts upward.',
          answer: '1',
        );
        await _tap(tester, 'Done');
        await tester.tap(
          find.bySemanticsLabel(ManualQuestionTile.moreLabelOf(1)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'actions sheet');
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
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

  group('code in a question (D-50)', () {
    Finder codeText() => find.descendant(
      of: find.byKey(ManualQuestionScreen.codeKey),
      matching: find.byType(TextField),
    );

    ManualQuestion first(WidgetTester tester) => container(
      tester,
    ).read(manualQuizControllerProvider(null)).requireValue.questions.first;

    Future<void> writeCode(WidgetTester tester) async {
      await _tapKey(tester, ManualQuestionScreen.addCodeKey);
      expect(find.byType(CodeEntryField), findsOneWidget);
      expect(
        tester.widget<TextField>(codeText()).focusNode!.hasFocus,
        isTrue,
        reason: 'the cursor goes in the code',
      );
      await _enter(tester, codeText(), 'x = 3\nprint(x * 2)');
      await _tapKey(tester, AppDropdown.boxKey);
      await _tap(tester, 'Python');
    }

    testWidgets('Add code opens a code block; x takes it out', (tester) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _write(tester, prompt: 'What does this print?');
      await writeCode(tester);
      expect(first(tester).code, 'x = 3\nprint(x * 2)');
      expect(first(tester).codeLanguage, 'python');

      await _tapKey(tester, ManualQuestionScreen.removeCodeKey);
      expect(find.byType(CodeEntryField), findsNothing);
      expect(find.byKey(ManualQuestionScreen.addCodeKey), findsOneWidget);
      expect((first(tester).code, first(tester).codeLanguage), ('', ''));
    });

    testWidgets('the saved quiz keeps the code; the page shows it again', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.manualQuiz);
      await _enter(tester, _title, 'Python Basics');
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _write(
        tester,
        prompt: 'What does this print?',
        answer: '6',
        wrong: ['5'],
      );
      await writeCode(tester);
      await _tap(tester, ManualQuestionScreen.doneLabel);
      await _tap(tester, 'Preview quiz');
      await _tap(tester, 'Save quiz');
      final saved = await container(
        tester,
      ).read(quizRepositoryProvider).fetchQuestions('manual-1');
      expect(saved.single.code, 'x = 3\nprint(x * 2)');
      expect(saved.single.codeLanguage, 'python');
    });

    testWidgets('fits a 360 phone with the code block open', (tester) async {
      await pumpHome(
        tester,
        location: Routes.manualQuiz,
        size: const Size(360, 640),
      );
      await _tapKey(tester, ManualQuizEditorScreen.addQuestionKey);
      await _tapKey(tester, ManualQuestionScreen.addCodeKey);
      expect(find.byType(CodeEntryField), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
