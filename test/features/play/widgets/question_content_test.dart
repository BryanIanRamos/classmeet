import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/feedback/app_feedback_card.dart';
import 'package:classmeet/core/widgets/inputs/app_text_field.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/quiz_run_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/question_content.dart';
import 'package:classmeet/features/play/presentation/widgets/question_discussion.dart';
import 'package:classmeet/features/play/presentation/widgets/question_header.dart';
import 'package:classmeet/features/play/presentation/widgets/question_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

/// What the screen calls, in order, when the content's callbacks fire.
Future<List<String>> _pump(
  WidgetTester tester,
  QuizRun run, {
  double width = 394,
  double textScale = 1,
  QuestionComments? comments,
  Key? feedbackKey,
}) async {
  final calls = <String>[];
  await pumpQuestionWidget(
    tester,
    QuestionContent(
      run: run,
      onSelect: (i) => calls.add('select $i'),
      onTyped: (text) => calls.add('typed $text'),
      onSubmitTyped: () => calls.add('submit'),
      onOpenDiscussion: () => calls.add('open'),
      onReply: () => calls.add('reply'),
      onReport: (_) => calls.add('report'),
      feedbackKey: feedbackKey,
    ),
    width: width,
    textScale: textScale,
    scrollable: true,
    overrides: [
      commentRepositoryProvider.overrideWithValue(
        comments ?? QuestionComments([]),
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 24, 19, 30)),
    ],
  );
  await tester.pumpAndSettle();
  return calls;
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The question block ("Frame 13"): the container under the header.
Finder get _block => find.ancestor(
  of: find.byType(QuestionOptions),
  matching: find.byType(Container),
);

BoxDecoration _decoration(WidgetTester tester) =>
    tester.widget<Container>(_block.first).decoration! as BoxDecoration;

void main() {
  setUpAll(loadAppFonts);

  group('answering (frame 124)', () {
    testWidgets('is the header and a 368 tall block: 440 in all', (
      tester,
    ) async {
      await _pump(tester, runOf());
      expect(
        tester.getSize(find.byType(QuestionContent)),
        const Size(394, 72 + 368),
      );
      expect(tester.getSize(find.byType(QuestionHeader)).height, 72);
      // 12 in, the question block of 80, 16, then the options (248).
      final prompt = _rect(tester, find.text(designQuestion.prompt));
      expect(prompt.left, 12);
      expect(prompt.top, 72 + 12 + 20 + 4, reason: 'under the 20 tall topic');
      final options = _rect(tester, find.byType(QuestionOptions));
      expect(options.top, 72 + 12 + 80 + 16);
      expect(options.size, const Size(370, 248));
      expect(options.bottom + 12, 72 + 368);
      // No feedback, no discussion, no divider.
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(find.byType(QuestionDiscussion), findsNothing);
      expect(_decoration(tester).border, isNull);
    });

    testWidgets('names the topic: the question\'s own, else the quiz', (
      tester,
    ) async {
      await _pump(tester, runOf());
      expect(find.text('INTRO TO COMPUTING QUIZ'), findsOneWidget);
      await _pump(
        tester,
        runOf(questions: [designQuestion.copyWith(category: 'Hardware')]),
      );
      expect(find.text('HARDWARE'), findsOneWidget);
      expect(find.text('INTRO TO COMPUTING QUIZ'), findsNothing);
    });

    testWidgets('shows the question number, mode, type and hearts', (
      tester,
    ) async {
      await _pump(
        tester,
        runOf(
          questions: [
            designQuestion,
            designQuestion.copyWith(type: QuestionType.trueOrFalse),
          ],
          index: 1,
          hearts: 3,
        ),
      );
      final header = tester.widget<QuestionHeader>(find.byType(QuestionHeader));
      expect(header.number, 2);
      expect(header.total, 2);
      expect(header.mode, GameMode.reviewerQuest);
      expect(header.typeLabel, 'True or false');
      expect(header.heartsLeft, 3);
    });

    testWidgets('options call onSelect; the typed box calls onTyped', (
      tester,
    ) async {
      final calls = await _pump(tester, runOf());
      await tester.tap(find.text('Hard drive'));
      expect(calls, ['select 2']);
      final typed = await _pump(tester, runOf(questions: [identification(1)]));
      await tester.enterText(find.byType(AppTextField), 'RAM');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(typed, ['typed RAM', 'submit']);
    });
  });

  group('a right answer (frame 125)', () {
    final run = runOf(phase: QuizRunPhase.correct, selected: 1, tries: 1);

    testWidgets('adds the feedback card 16 under the options: 496 block', (
      tester,
    ) async {
      await _pump(tester, run);
      expect(
        tester.getSize(find.byType(QuestionContent)).height,
        72 + 496,
        reason: 'frame 125: 12 + 80 + 16 + 248 + 16 + 112 + 12',
      );
      final options = _rect(tester, find.byType(QuestionOptions));
      final card = _rect(tester, find.byType(AppFeedbackCard));
      expect(card.top - options.bottom, 16);
      expect(card.size, const Size(370, 112));
      expect(card.left, 12);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(find.text('+10 points'), findsOneWidget);
      expect(find.byType(QuestionDiscussion), findsNothing);
      expect(_decoration(tester).border, isNull);
    });

    testWidgets('the card has the explanation and where it came from', (
      tester,
    ) async {
      await _pump(tester, run);
      final card = tester.widget<AppFeedbackCard>(find.byType(AppFeedbackCard));
      expect(card.correct, isTrue);
      expect(card.answer, 'Central Processing Unit');
      expect(card.explanation, designQuestion.explanation);
      expect(card.source, designQuestion.sourceLabel);
      expect(card.points, 10);
    });

    testWidgets('a second try earns no points', (tester) async {
      await _pump(
        tester,
        runOf(phase: QuizRunPhase.correct, selected: 1, tries: 2),
      );
      expect(
        tester.widget<AppFeedbackCard>(find.byType(AppFeedbackCard)).points,
        0,
      );
      expect(find.byKey(const ValueKey('feedback-points')), findsNothing);
    });

    testWidgets('the options are locked', (tester) async {
      final calls = await _pump(tester, run);
      await tester.tap(find.text('Monitor'));
      expect(calls, isEmpty);
    });

    testWidgets('passes the key on, so the screen can scroll to the card', (
      tester,
    ) async {
      final key = GlobalKey();
      await _pump(tester, run, feedbackKey: key);
      expect(key.currentContext, isNotNull);
      expect(key.currentWidget, isA<AppFeedbackCard>());
    });
  });

  group('a revealed answer (frame 126)', () {
    final run = runOf(phase: QuizRunPhase.revealed, selected: 0, tries: 1);

    testWidgets('lists two options and a 110 card: a 367 block', (
      tester,
    ) async {
      await _pump(tester, run);
      expect(find.byType(AppAnswerOption), findsNWidgets(2));
      final options = _rect(tester, find.byType(QuestionOptions));
      expect(options.size, const Size(370, 116));
      final card = _rect(tester, find.byType(AppFeedbackCard));
      expect(card.top - options.bottom, 16);
      expect(card.size, const Size(370, 110));
      expect(
        find.text('Correct answer: Central Processing Unit'),
        findsOneWidget,
      );
      expect(find.textContaining('points'), findsNothing);

      // 12 + 80 + 16 + 116 + 16 + 110 + 16, and the 1 line of the divider.
      final block = _rect(tester, _block.first);
      expect(block.top, 72);
      expect(block.height, 367);
    });

    testWidgets('a Grey-200 line closes the block, 16 under the card', (
      tester,
    ) async {
      await _pump(tester, run);
      final border = _decoration(tester).border! as Border;
      expect(border.bottom.color, AppColors.grey200);
      expect(border.bottom.width, 1);
      expect(border.top, BorderSide.none);
      expect(border.left, BorderSide.none);
      expect(border.right, BorderSide.none);
      final card = _rect(tester, find.byType(AppFeedbackCard));
      final block = _rect(tester, _block.first);
      expect(block.bottom - card.bottom, 16 + 1);
    });

    testWidgets('the class discussion starts right under the line', (
      tester,
    ) async {
      await _pump(tester, run);
      expect(find.byType(QuestionDiscussion), findsOneWidget);
      final block = _rect(tester, _block.first);
      final discussion = _rect(tester, find.byType(QuestionDiscussion));
      expect(discussion.top, block.bottom);
      // Full width of the content, not inset by the 12 of the block.
      expect(discussion.left, 0);
      expect(discussion.width, 394);
      expect(find.text('Class discussion (0)'), findsOneWidget);
    });

    testWidgets('without "Student comments" there is no discussion or line', (
      tester,
    ) async {
      await _pump(
        tester,
        runOf(
          phase: QuizRunPhase.revealed,
          selected: 0,
          settings: const GameSettings(showComments: false),
        ),
      );
      expect(find.byType(QuestionDiscussion), findsNothing);
      expect(_decoration(tester).border, isNull);
      expect(
        tester.getSize(find.byType(QuestionContent)).height,
        72 + 12 + 80 + 16 + 116 + 16 + 110 + 12,
      );
    });

    testWidgets('the discussion calls back for its links', (tester) async {
      final calls = await _pump(
        tester,
        run,
        comments: QuestionComments([commentOf(1), commentOf(2)]),
      );
      await tapAndSettle(tester, find.text('View all'));
      await tapAndSettle(tester, find.text('Reply').first);
      await tapAndSettle(tester, find.text('Report').first);
      expect(calls, ['open', 'reply', 'report']);
    });

    testWidgets('a revealed answer nobody picked names the right option', (
      tester,
    ) async {
      await _pump(tester, runOf(phase: QuizRunPhase.revealed));
      expect(find.byType(AppAnswerOption), findsOneWidget);
      expect(
        tester.widget<AppAnswerOption>(find.byType(AppAnswerOption)).state,
        AppAnswerOptionState.correct,
      );
    });
  });

  group('a wrong answer (frame 129, behind the sheet)', () {
    testWidgets('marks the pick and shows no feedback, no discussion', (
      tester,
    ) async {
      await _pump(tester, runOf(phase: QuizRunPhase.wrong, selected: 0));
      expect(optionState(tester, 'Monitor'), AppAnswerOptionState.wrong);
      expect(find.byType(AppAnswerOption), findsNWidgets(4));
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(find.byType(QuestionDiscussion), findsNothing);
      expect(tester.getSize(find.byType(QuestionContent)).height, 72 + 368);
    });

    testWidgets('out of hearts looks the same', (tester) async {
      await _pump(
        tester,
        runOf(phase: QuizRunPhase.outOfHearts, selected: 0, hearts: 0),
      );
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(find.byType(QuestionDiscussion), findsNothing);
    });
  });

  group('small screens', () {
    for (final (name, run) in [
      ('answering', runOf()),
      ('correct', runOf(phase: QuizRunPhase.correct, selected: 1, tries: 1)),
      ('revealed', runOf(phase: QuizRunPhase.revealed, selected: 0)),
      ('wrong', runOf(phase: QuizRunPhase.wrong, selected: 0)),
    ]) {
      for (final (width, scale) in const [
        (328.0, 1.0),
        (328.0, questionLargeText),
      ]) {
        testWidgets('$name: no overflow at $width wide, text x$scale', (
          tester,
        ) async {
          await _pump(tester, run, width: width, textScale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
