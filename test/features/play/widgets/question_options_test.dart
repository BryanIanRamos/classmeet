import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/inputs/app_answer_field.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/features/play/application/quiz_run_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/question_options.dart';
import 'package:classmeet/features/play/presentation/widgets/question_typed_answer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

const _idle = AppAnswerOptionState.idle;
const _picked = AppAnswerOptionState.picked;
const _right = AppAnswerOptionState.correct;
const _wrong = AppAnswerOptionState.wrong;
const _missed = AppAnswerOptionState.revealed;

/// The rows of a run as plain records, for comparing.
List<(String, AppAnswerOptionState, int?)> _rows(QuizRun run) => [
  for (final row in questionOptionRows(run)) (row.label, row.state, row.index),
];

const _cpu = 'Central Processing Unit';

/// The identification question of the tests: its one option is the answer.
final _typed = [identification(1)];

void main() {
  setUpAll(loadAppFonts);

  group('questionOptionRows (multiple choice)', () {
    test('answering lists every option, the picked one filled', () {
      expect(_rows(runOf()), [
        ('Monitor', _idle, 0),
        (_cpu, _idle, 1),
        ('Hard drive', _idle, 2),
        ('Keyboard', _idle, 3),
      ]);
      expect(_rows(runOf(selected: 2)).map((r) => r.$2), [
        _idle,
        _idle,
        _picked,
        _idle,
      ]);
    });

    test('a wrong answer marks the pick and hides the right option', () {
      final rows = _rows(runOf(phase: QuizRunPhase.wrong, selected: 0));
      expect(rows.map((r) => r.$2), [_wrong, _idle, _idle, _idle]);
      expect(rows.map((r) => r.$3), everyElement(isNull), reason: 'locked');
    });

    test('out of hearts looks like a wrong answer', () {
      final rows = _rows(runOf(phase: QuizRunPhase.outOfHearts, selected: 3));
      expect(rows.map((r) => r.$2), [_idle, _idle, _idle, _wrong]);
      expect(rows.map((r) => r.$3), everyElement(isNull));
    });

    test('a right answer marks the right option and locks the rest', () {
      final rows = _rows(runOf(phase: QuizRunPhase.correct, selected: 1));
      expect(rows.map((r) => r.$2), [_idle, _right, _idle, _idle]);
      expect(rows.map((r) => r.$3), everyElement(isNull));
    });

    test('a revealed answer lists every option: pick, right one, rest', () {
      expect(_rows(runOf(phase: QuizRunPhase.revealed, selected: 0)), [
        ('Monitor', _wrong, null),
        (_cpu, _missed, null),
        ('Hard drive', _idle, null),
        ('Keyboard', _idle, null),
      ]);
      expect(
        _rows(
          runOf(phase: QuizRunPhase.revealed, selected: 3),
        ).map((r) => r.$2),
        [_idle, _missed, _idle, _wrong],
      );
    });

    test('a revealed answer nobody picked marks only the right option', () {
      expect(_rows(runOf(phase: QuizRunPhase.revealed)).map((r) => r.$2), [
        _idle,
        _missed,
        _idle,
        _idle,
      ]);
    });
  });

  group('questionOptionRows (identification, GAP-16)', () {
    QuizRun typed(QuizRunPhase phase, String text) =>
        runOf(questions: _typed, phase: phase, typed: text);

    test('has no options to list while it is answered', () {
      expect(_rows(typed(QuizRunPhase.answering, 'ram')), isEmpty);
    });

    test('a right answer is what was typed, in green', () {
      expect(_rows(typed(QuizRunPhase.correct, ' central processing unit ')), [
        ('central processing unit', _right, null),
      ]);
    });

    test('a wrong answer is what was typed, in Talon', () {
      expect(_rows(typed(QuizRunPhase.wrong, 'RAM')), [('RAM', _wrong, null)]);
      expect(_rows(typed(QuizRunPhase.outOfHearts, 'RAM')), [
        ('RAM', _wrong, null),
      ]);
      expect(_rows(typed(QuizRunPhase.wrong, '  ')), isEmpty);
    });

    test('a revealed answer adds the right one under what was typed', () {
      expect(_rows(typed(QuizRunPhase.revealed, 'RAM')), [
        ('RAM', _wrong, null),
        (_cpu, _missed, null),
      ]);
      expect(_rows(typed(QuizRunPhase.revealed, '')), [(_cpu, _missed, null)]);
    });
  });

  group('QuestionOptions', () {
    Future<List<int>> pumpOptions(
      WidgetTester tester,
      QuizRun run, {
      double width = 370,
      double textScale = 1,
      List<String>? typed,
    }) async {
      final picks = <int>[];
      await pumpQuestionWidget(
        tester,
        QuestionOptions(
          run: run,
          onSelect: picks.add,
          onTyped: typed?.add ?? (_) {},
          onSubmitTyped: () => typed?.add('<done>'),
        ),
        width: width,
        textScale: textScale,
      );
      return picks;
    }

    testWidgets('four options are 50 tall and 16 apart: 248 (frame 124)', (
      tester,
    ) async {
      await pumpOptions(tester, runOf());
      expect(
        tester.getSize(find.byType(QuestionOptions)),
        const Size(370, 248),
      );
      final rects = [
        for (var i = 0; i < 4; i++)
          tester.getRect(find.byKey(ValueKey('question-option-$i'))),
      ];
      for (final rect in rects) {
        expect(rect.size, const Size(370, 50));
      }
      for (var i = 1; i < 4; i++) {
        expect(rects[i].top - rects[i - 1].bottom, 16);
      }
    });

    testWidgets('a tap picks the option while the run takes an answer', (
      tester,
    ) async {
      final picks = await pumpOptions(tester, runOf());
      await tester.tap(find.text('Hard drive'));
      await tester.tap(find.text(_cpu));
      expect(picks, [2, 1]);
    });

    for (final (name, run) in [
      ('checked', runOf(phase: QuizRunPhase.wrong, selected: 0)),
      ('right', runOf(phase: QuizRunPhase.correct, selected: 1)),
      ('revealed', runOf(phase: QuizRunPhase.revealed, selected: 0)),
      ('out of hearts', runOf(phase: QuizRunPhase.outOfHearts, selected: 0)),
      ('saving', runOf(selected: 0, saving: true)),
    ]) {
      testWidgets('no pick while it is $name', (tester) async {
        final picks = await pumpOptions(tester, run);
        for (final text in ['Monitor', _cpu, 'Hard drive', 'Keyboard']) {
          final finder = find.text(text);
          if (finder.evaluate().isEmpty) continue;
          await tester.tap(finder);
        }
        expect(picks, isEmpty);
        for (final option in tester.widgetList<AppAnswerOption>(
          find.byType(AppAnswerOption),
        )) {
          expect(option.onTap, isNull);
        }
      });
    }

    testWidgets('the states are drawn with the Sprout and Talon looks', (
      tester,
    ) async {
      await pumpOptions(
        tester,
        runOf(phase: QuizRunPhase.revealed, selected: 0),
      );
      expect(find.byType(AppAnswerOption), findsNWidgets(4));
      expect(
        tester.getSize(find.byType(QuestionOptions)),
        const Size(370, 248),
        reason: 'four rows of 50, 16 apart (QF4)',
      );
      BoxDecoration decoration(int row) =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byKey(ValueKey('question-option-$row')),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration(0).color, AppColors.talon50);
      expect(decoration(1).color, AppColors.sprout50);
      expect(decoration(2).color, AppColors.grey50);
    });

    testWidgets('a long option wraps instead of overflowing', (tester) async {
      await pumpOptions(
        tester,
        runOf(questions: [multipleChoice(1)]),
        width: 220,
        textScale: questionLargeText,
      );
      expect(tester.takeException(), isNull);
    });

    group('an identification question', () {
      testWidgets('shows the answer box, not the options', (tester) async {
        await pumpOptions(tester, runOf(questions: _typed));
        expect(find.byType(AppAnswerOption), findsNothing);
        expect(find.byType(QuestionTypedAnswer), findsOneWidget);
        expect(find.byType(AppAnswerField), findsOneWidget);
        expect(find.text('Type your answer…'), findsOneWidget);
      });

      testWidgets('reports the typing and the Done key', (tester) async {
        final typed = <String>[];
        await pumpOptions(tester, runOf(questions: _typed), typed: typed);
        await tester.enterText(find.byType(AppAnswerField), 'RAM');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        expect(typed, ['RAM', '<done>']);
      });

      testWidgets('keeps suggestions and autocorrect off', (tester) async {
        await pumpOptions(tester, runOf(questions: _typed));
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.autocorrect, isFalse);
        expect(field.enableSuggestions, isFalse);
        expect(field.textInputAction, TextInputAction.done);
      });

      testWidgets('waits while an answer is saved', (tester) async {
        await pumpOptions(tester, runOf(questions: _typed, saving: true));
        expect(
          tester.widget<AppAnswerField>(find.byType(AppAnswerField)).enabled,
          isFalse,
        );
      });

      testWidgets('a new try, or a new question, empties the box', (
        tester,
      ) async {
        Future<void> pumpRun(QuizRun run) => pumpQuestionWidget(
          tester,
          QuestionOptions(
            run: run,
            onSelect: (_) {},
            onTyped: (_) {},
            onSubmitTyped: () {},
          ),
          width: 370,
        );
        String text() => tester
            .widget<EditableText>(find.byType(EditableText))
            .controller
            .text;

        await pumpRun(runOf(questions: _typed));
        await tester.enterText(find.byType(AppAnswerField), 'RAM');
        expect(text(), 'RAM');
        // The same question and try: the box keeps its text.
        await pumpRun(runOf(questions: _typed, typed: 'RAM'));
        expect(text(), 'RAM');
        // Another try.
        await pumpRun(runOf(questions: _typed, tries: 1));
        expect(text(), isEmpty);
        await tester.enterText(find.byType(AppAnswerField), 'ROM');
        // Another question.
        await pumpRun(
          runOf(questions: [identification(1), identification(2)], index: 1),
        );
        expect(text(), isEmpty);
      });

      testWidgets('after the check the box gives way to the rows', (
        tester,
      ) async {
        await pumpOptions(
          tester,
          runOf(questions: _typed, phase: QuizRunPhase.wrong, typed: 'RAM'),
        );
        expect(find.byType(AppAnswerField), findsNothing);
        expect(find.text('RAM'), findsOneWidget);
        expect(
          tester.widget<AppAnswerOption>(find.byType(AppAnswerOption)).state,
          _wrong,
        );
      });
    });
  });
}
