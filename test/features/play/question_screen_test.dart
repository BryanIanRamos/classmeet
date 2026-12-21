import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_feedback_card.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_answer_field.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/presentation/screens/question_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/assigned_review.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_composer.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/question_comment_tile.dart';
import 'package:classmeet/features/play/presentation/widgets/question_discussion.dart';
import 'package:classmeet/features/play/presentation/widgets/question_footer.dart';
import 'package:classmeet/features/play/presentation/widgets/question_hearts.dart';
import 'package:classmeet/features/play/presentation/widgets/question_out_of_hearts_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/wrong_answer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'question_test_helpers.dart';

const _idle = AppAnswerOptionState.idle;
const _picked = AppAnswerOptionState.picked;
const _right = AppAnswerOptionState.correct;
const _wrong = AppAnswerOptionState.wrong;

/// The states of the four options of the sample question, in order.
List<AppAnswerOptionState> _states(WidgetTester tester) => [
  for (final label in [wrongOption, rightOption, ...otherOptions])
    optionState(tester, label),
];

/// The attempt's state as the screen shows it: hearts in play.
int _fullHearts(WidgetTester tester) => [
  for (var i = 0; i < Attempt.maxHearts; i++)
    tester.widget<Icon>(find.byKey(ValueKey('heart-$i'))).color,
].where((color) => color == QuestionHearts.fullColor).length;

Finder _sheet() => find.byType(WrongAnswerSheet);

void main() {
  // Real type, so the wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('QuestionScreen (124)', () {
    testWidgets('opens at the first question, nothing picked', (tester) async {
      await openQuestion(tester);
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.text('Question 1 of 20'), findsOneWidget);
      expect(find.text('Reviewer Quest'), findsOneWidget);
      expect(find.text('Multiple choice'), findsOneWidget);
      // The sample question's topic, in capitals (QS2).
      expect(find.text('INTRO TO COMPUTING'), findsOneWidget);
      expect(
        find.text(
          'Which part of the computer carries out instructions from programs?',
        ),
        findsOneWidget,
      );
      expect(_states(tester), everyElement(_idle));
      expect(_fullHearts(tester), 5);
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(find.text('Class discussion (13)'), findsNothing);
      expect(isEnabled(tester, 'Check answer'), isFalse);
    });

    testWidgets('picking an option selects it, and enables Check answer', (
      tester,
    ) async {
      await openQuestion(tester);
      await tapAndSettle(tester, option(rightOption));
      expect(_states(tester), [_idle, _picked, _idle, _idle]);
      expect(isEnabled(tester, 'Check answer'), isTrue);
      // Another pick moves the choice.
      await tapAndSettle(tester, option(wrongOption));
      expect(_states(tester), [_picked, _idle, _idle, _idle]);
    });

    testWidgets('Check answer records the answer once', (tester) async {
      final attempts = await openQuestion(tester);
      await answer(tester, rightOption);
      final record = attempts.recorded.single;
      expect(record.questionId, 'intro-computing-q1');
      expect(record.chosenIndex, 1);
      expect(record.isCorrect, isTrue);
      expect(record.tries, 1);
    });
  });

  group('a right answer (125)', () {
    testWidgets('turns the option Sprout and says Correct! (QF3)', (
      tester,
    ) async {
      await openQuestion(tester);
      await answer(tester, rightOption);
      expect(_states(tester), [_idle, _right, _idle, _idle]);
      final card = tester.widget<AppFeedbackCard>(find.byType(AppFeedbackCard));
      expect(card.correct, isTrue);
      expect(card.look, AppFeedbackLook.large);
      expect(find.text('Correct!'), findsOneWidget);
      expect(
        find.textContaining('points'),
        findsNothing,
        reason: 'v2: no chip',
      );
      expect(
        find.text(
          'Correct answer: Central Processing Unit. The CPU executes program '
          'instructions and performs calculations and control operations.',
        ),
        findsOneWidget,
      );
      expect(find.text('Week 1 · Computer Basics'), findsOneWidget);
      // 125 has no discussion; it belongs to the revealed answer.
      expect(find.text('Class discussion (13)'), findsNothing);
      expect(_fullHearts(tester), 5);
    });

    testWidgets('locks the options and offers Next question (INC-4)', (
      tester,
    ) async {
      final attempts = await openQuestion(tester);
      await answer(tester, rightOption);
      expect(button('Next question'), findsOneWidget);
      expect(button('Check answer'), findsNothing);
      await tester.tap(option(wrongOption));
      await tester.pumpAndSettle();
      expect(_states(tester), [_idle, _right, _idle, _idle], reason: 'locked');
      expect(attempts.recorded, hasLength(1));
    });

    testWidgets('a right answer on the second try earns no points', (
      tester,
    ) async {
      await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Try again'));
      await answer(tester, rightOption);
      expect(find.text('Correct!'), findsOneWidget);
      expect(find.textContaining('points'), findsNothing);
    });
  });

  group('a wrong answer (129)', () {
    testWidgets('takes a heart and asks what to do', (tester) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      expect(attempts.recorded.single.isCorrect, isFalse);
      expect(_fullHearts(tester), 4);
      expect(_sheet(), findsOneWidget);
      expect(find.text('Not quite!'), findsOneWidget);
      expect(find.text('Every mistake is a chance to learn.'), findsOneWidget);
      expect(find.text('YOUR ANSWER'), findsOneWidget);
      expect(
        find.descendant(of: _sheet(), matching: find.text(wrongOption)),
        findsOneWidget,
      );
      expect(button('Try again'), findsOneWidget);
      expect(button('Reveal answer & comments'), findsOneWidget);
      // Behind the sheet the pick is Talon and the right answer still hidden.
      expect(_states(tester), [_wrong, _idle, _idle, _idle]);
      expect(find.byType(AppFeedbackCard), findsNothing);
    });

    testWidgets('Try again goes back to the same question with no pick', (
      tester,
    ) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Try again'));
      expect(_sheet(), findsNothing);
      expect(find.text('Question 1 of 20'), findsOneWidget);
      expect(_states(tester), everyElement(_idle));
      expect(isEnabled(tester, 'Check answer'), isFalse);
      expect(_fullHearts(tester), 4, reason: 'the heart stays gone');
      // Picking again records a second try.
      await answer(tester, rightOption);
      expect(attempts.recorded.last.tries, 2);
    });

    testWidgets('the sheet opens again after another wrong answer', (
      tester,
    ) async {
      await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Try again'));
      await answer(tester, otherOptions.first);
      expect(_sheet(), findsOneWidget);
      expect(_fullHearts(tester), 3);
      expect(
        find.descendant(of: _sheet(), matching: find.text(otherOptions.first)),
        findsOneWidget,
      );
    });

    testWidgets('Reveal shows the answer, with the discussion (126)', (
      tester,
    ) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(_sheet(), findsNothing);
      expect(attempts.recorded.last.wasRevealed, isTrue);
      // Every option stays (QF4): the pick, and the right one unpicked.
      expect(find.byType(AppAnswerOption), findsNWidgets(4));
      expect(optionState(tester, wrongOption), _wrong);
      expect(optionState(tester, rightOption), AppAnswerOptionState.revealed);
      final card = tester.widget<AppFeedbackCard>(find.byType(AppFeedbackCard));
      expect(card.correct, isFalse);
      expect(find.text('Not quite'), findsOneWidget);
      expect(
        find.textContaining('Correct answer: Central Processing Unit.'),
        findsOneWidget,
      );
      expect(find.textContaining('points'), findsNothing);
      expect(find.text('Class discussion (13)'), findsOneWidget);
      expect(find.byType(QuestionCommentTile), findsNWidgets(2));
      expect(find.text('Bryan Ramos'), findsOneWidget);
      expect(find.text('Ara Matias'), findsOneWidget);
      expect(find.text('View all'), findsOneWidget);
      expect(button('Next question'), findsOneWidget);
      expect(_fullHearts(tester), 4, reason: 'a reveal costs no heart');
    });
  });

  group('asking before revealing', () {
    testWidgets("Don't ask again with Reveal reveals the next wrong answer", (
      tester,
    ) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, find.byKey(const ValueKey('dont-ask-again')));
      await tapAndSettle(tester, button('Reveal answer & comments'));
      await tapAndSettle(tester, button('Next question'));
      expect(find.text('Question 2 of 20'), findsOneWidget);
      // The next wrong answer goes straight to the answer: no sheet.
      await answer(tester, 'Monitor');
      expect(_sheet(), findsNothing);
      expect(find.textContaining('Correct answer: Keyboard.'), findsOneWidget);
      expect(attempts.recorded.last.wasRevealed, isTrue);
      expect(_fullHearts(tester), 3);
    });

    testWidgets("Don't ask again with Try again also stops the question", (
      tester,
    ) async {
      await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, find.byKey(const ValueKey('dont-ask-again')));
      await tapAndSettle(tester, button('Try again'));
      expect(_sheet(), findsNothing);
      await answer(tester, otherOptions.first);
      expect(_sheet(), findsNothing);
      expect(
        find.textContaining('Correct answer: Central Processing Unit.'),
        findsOneWidget,
      );
    });

    testWidgets('the game settings can turn the question off', (tester) async {
      final attempts = await openQuestion(
        tester,
        attempts: QuestionAttempts(
          newAttempt(settings: const GameSettings(askBeforeReveal: false)),
        ),
      );
      await answer(tester, wrongOption);
      expect(_sheet(), findsNothing);
      expect(attempts.recorded, hasLength(2));
      expect(attempts.recorded.last.wasRevealed, isTrue);
      expect(_fullHearts(tester), 4);
      expect(find.text('Class discussion (13)'), findsOneWidget);
    });

    testWidgets('the game settings can hide the discussion', (tester) async {
      await openQuestion(
        tester,
        attempts: QuestionAttempts(
          newAttempt(settings: const GameSettings(showComments: false)),
        ),
      );
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(find.byType(AppFeedbackCard), findsOneWidget);
      expect(find.textContaining('Class discussion'), findsNothing);
      expect(find.byType(QuestionCommentTile), findsNothing);
    });
  });

  group('next question', () {
    testWidgets('moves on, with the bar one question further', (tester) async {
      await openQuestion(tester);
      double bar() =>
          tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value;
      expect(bar(), 0, reason: 'no question done yet (QS1)');
      await answer(tester, rightOption);
      expect(bar(), closeTo(1 / 20, 1e-9), reason: 'answered: done (INC-66)');
      await tapAndSettle(tester, button('Next question'));
      expect(find.text('Question 2 of 20'), findsOneWidget);
      expect(
        find.text('Which device is used to enter text into a computer?'),
        findsOneWidget,
      );
      expect(bar(), closeTo(1 / 20, 1e-9), reason: 'QS2');
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(isEnabled(tester, 'Check answer'), isFalse);
      expect(
        [
          for (final l in ['Monitor', 'Printer', 'Keyboard', 'Speaker']) l,
        ].map((l) => optionState(tester, l)),
        everyElement(_idle),
      );
    });

    testWidgets('the next question starts at the top', (tester) async {
      await openQuestion(
        tester,
        size: const Size(360, 640),
        questions: [
          multipleChoice(1, sourceLabel: 'Source'),
          multipleChoice(2),
        ],
      );
      await answer(tester, 'B');
      final scroll = find.byType(SingleChildScrollView).first;
      final position = tester.state<ScrollableState>(
        find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
      );
      expect(position.position.pixels, greaterThan(0), reason: 'card scrolled');
      await tapAndSettle(tester, button('Next question'));
      final next = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(next.position.pixels, 0);
      expect(find.text('Question 2 of 2'), findsOneWidget);
    });
  });

  group('the end of the run', () {
    final single = [multipleChoice(1)];

    testWidgets('the last question says Finish quiz and opens the results', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        questions: single,
        attempts: QuestionAttempts(newAttempt(total: 1)),
      );
      await answer(tester, 'B');
      expect(button('Next question'), findsNothing);
      await tapAndSettle(tester, button('Finish quiz'));
      expect(attempts.finishes, 1);
      expect(location(tester), Routes.quizResults(runId));
      expect(find.byType(QuizResultsScreen), findsOneWidget);
      // The results replaced the run: Back leaves for where it was opened.
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a revealed last question ends the same way', (tester) async {
      final attempts = await openQuestion(
        tester,
        questions: single,
        attempts: QuestionAttempts(newAttempt(total: 1)),
      );
      await answer(tester, 'A');
      await tapAndSettle(tester, button('Reveal answer & comments'));
      await tapAndSettle(tester, button('Finish quiz'));
      expect(attempts.finishes, 1);
      expect(location(tester), Routes.quizResults(runId));
    });

    testWidgets('a double tap on Finish quiz ends the run once', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        questions: single,
        attempts: QuestionAttempts(newAttempt(total: 1)),
      );
      await answer(tester, 'B');
      attempts.gate = Completer<void>();
      await tester.tap(button('Finish quiz'));
      await tester.pump();
      expect(isEnabled(tester, 'Finish quiz'), isFalse);
      await tester.tap(button('Finish quiz'), warnIfMissed: false);
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(attempts.finishes, 1);
      expect(location(tester), Routes.quizResults(runId));
    });

    testWidgets('a failed end shows a notice, and the button tries again', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        questions: single,
        attempts: QuestionAttempts(newAttempt(total: 1)),
      );
      await answer(tester, 'B');
      attempts.fail = true;
      await tapAndSettle(tester, button('Finish quiz'));
      expect(find.text(QuestionScreen.finishFailure), findsOneWidget);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(isEnabled(tester, 'Finish quiz'), isTrue);
      expect(location(tester), Routes.question(runId));
      attempts.fail = false;
      await tapAndSettle(tester, button('Finish quiz'));
      expect(find.text(QuestionScreen.finishFailure), findsNothing);
      expect(location(tester), Routes.quizResults(runId));
    });

    testWidgets('a finished run opens the results at once', (tester) async {
      await openQuestion(
        tester,
        attempts: QuestionAttempts(newAttempt(finishedAt: DateTime(2026))),
      );
      expect(location(tester), Routes.quizResults(runId));
      expect(find.byType(QuestionScreen), findsNothing);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a run with answers goes on at its first open question', (
      tester,
    ) async {
      await openQuestion(
        tester,
        attempts: QuestionAttempts(
          newAttempt(
            hearts: 4,
            answers: const [
              AnswerRecord(
                questionId: 'intro-computing-q1',
                chosenIndex: 1,
                isCorrect: true,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Question 2 of 20'), findsOneWidget);
      expect(_fullHearts(tester), 4);
    });
  });

  group('out of hearts (GAP-18)', () {
    testWidgets('the last heart ends the run with a sheet to the results', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        attempts: QuestionAttempts(newAttempt(hearts: 1)),
      );
      await answer(tester, wrongOption);
      expect(_fullHearts(tester), 0);
      expect(find.byType(OutOfHeartsSheet), findsOneWidget);
      expect(_sheet(), findsNothing);
      expect(find.text('Out of hearts'), findsOneWidget);
      expect(find.text(OutOfHeartsSheet.message), findsOneWidget);
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(attempts.recorded, hasLength(1), reason: 'no reveal');
      await tapAndSettle(tester, button('See results'));
      expect(attempts.finishes, 1);
      expect(location(tester), Routes.quizResults(runId));
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a double tap on See results ends the run once', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        attempts: QuestionAttempts(newAttempt(hearts: 1)),
      );
      await answer(tester, wrongOption);
      attempts.gate = Completer<void>();
      await tester.tap(button('See results'));
      await tester.pump();
      expect(isEnabled(tester, 'See results'), isFalse);
      await tester.tap(button('See results'), warnIfMissed: false);
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(attempts.finishes, 1);
    });

    testWidgets('a failed end shows a notice, and the button tries again', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        attempts: QuestionAttempts(newAttempt(hearts: 1)),
      );
      await answer(tester, wrongOption);
      attempts.fail = true;
      await tapAndSettle(tester, button('See results'));
      expect(find.text(OutOfHeartsSheet.failedTitle), findsOneWidget);
      expect(isEnabled(tester, 'See results'), isTrue);
      attempts.fail = false;
      await tapAndSettle(tester, button('See results'));
      expect(location(tester), Routes.quizResults(runId));
    });

    testWidgets('a run that is already out of hearts shows the sheet', (
      tester,
    ) async {
      await openQuestion(
        tester,
        attempts: QuestionAttempts(newAttempt(hearts: 0)),
      );
      expect(find.byType(OutOfHeartsSheet), findsOneWidget);
    });
  });

  group('an identification question (GAP-16)', () {
    final typed = [identification(1)];

    Finder field() => find.byType(AppAnswerField);

    /// Types [text], and lets the screen see it.
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(field(), text);
      await tester.pump();
    }

    testWidgets('is answered in words, with no options', (tester) async {
      await openQuestion(tester, questions: typed);
      expect(find.byType(AppAnswerOption), findsNothing);
      expect(find.text('Identification'), findsOneWidget);
      expect(field(), findsOneWidget);
      expect(isEnabled(tester, 'Check answer'), isFalse);
      await type(tester, '   ');
      expect(isEnabled(tester, 'Check answer'), isFalse);
      await type(tester, 'central processing  UNIT');
      expect(isEnabled(tester, 'Check answer'), isTrue);
    });

    testWidgets('a right answer, whatever its case, is Correct!', (
      tester,
    ) async {
      final attempts = await openQuestion(tester, questions: typed);
      await type(tester, 'central processing  UNIT');
      await tapAndSettle(tester, button('Check answer'));
      expect(find.text('Correct!'), findsOneWidget);
      expect(field(), findsNothing);
      // What was typed shows as the right option.
      expect(
        optionState(tester, 'central processing  UNIT'),
        AppAnswerOptionState.correct,
      );
      expect(attempts.recorded.single.isCorrect, isTrue);
      expect(attempts.recorded.single.chosenIndex, -1);
    });

    testWidgets('the Done key checks the answer', (tester) async {
      final attempts = await openQuestion(tester, questions: typed);
      await type(tester, 'Central Processing Unit');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(attempts.recorded, hasLength(1));
      expect(find.text('Correct!'), findsOneWidget);
    });

    testWidgets('a wrong answer asks, and Try again empties the box', (
      tester,
    ) async {
      await openQuestion(tester, questions: typed);
      await type(tester, 'RAM');
      await tapAndSettle(tester, button('Check answer'));
      expect(_sheet(), findsOneWidget);
      expect(
        find.descendant(of: _sheet(), matching: find.text('RAM')),
        findsOneWidget,
      );
      expect(optionState(tester, 'RAM'), _wrong);
      await tapAndSettle(tester, button('Try again'));
      expect(field(), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
      expect(isEnabled(tester, 'Check answer'), isFalse);
    });

    testWidgets('Reveal lists what was typed and the right answer', (
      tester,
    ) async {
      await openQuestion(tester, questions: typed);
      await type(tester, 'RAM');
      await tapAndSettle(tester, button('Check answer'));
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(optionState(tester, 'RAM'), _wrong);
      expect(
        optionState(tester, 'Central Processing Unit'),
        AppAnswerOptionState.revealed,
      );
      expect(
        find.textContaining('Correct answer: Central Processing Unit.'),
        findsOneWidget,
      );
    });
  });

  group('loading, empty and error', () {
    testWidgets('a loader shows while the run loads', (tester) async {
      final attempts = QuestionAttempts(newAttempt())
        ..fetchGate = Completer<void>();
      await openQuestion(tester, attempts: attempts, navigate: false);
      unawaited(router(tester).push(Routes.question(runId)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.text('Question 1 of 20'), findsNothing);
      expect(find.byType(AppFeedbackCard), findsNothing);
      attempts.fetchGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('Question 1 of 20'), findsOneWidget);
    });

    testWidgets('empty scenario: a quiz without questions', (tester) async {
      await openQuestion(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(QuestionScreen.emptyTitle), findsOneWidget);
      expect(find.text(QuestionScreen.emptyMessage), findsOneWidget);
      expect(find.byType(AppAnswerOption), findsNothing);
      expect(button('Check answer'), findsNothing);
      await tapAndSettle(tester, button(QuestionScreen.emptyAction));
      expect(location(tester), Routes.home);
    });

    testWidgets('error scenario: a retryable error', (tester) async {
      await openQuestion(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(AppAnswerOption), findsNothing);
      expect(find.text('Question 1 of 20'), findsNothing);
    });

    testWidgets('retry loads the run again', (tester) async {
      final attempts = QuestionAttempts(newAttempt())..failFetch = true;
      await openQuestion(tester, attempts: attempts);
      expect(find.byType(ErrorState), findsOneWidget);
      final fetches = attempts.fetches;
      attempts.failFetch = false;
      await tapAndSettle(tester, button('Try again'));
      expect(attempts.fetches, greaterThan(fetches));
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('Question 1 of 20'), findsOneWidget);
    });

    testWidgets('an unknown run shows an error state', (tester) async {
      // The fake attempts know "attempt-0" and "attempt-1" only.
      await pumpAnyRun(tester, 'nope');
      expect(find.byType(ErrorState), findsOneWidget);
    });
  });

  group('a failed save', () {
    testWidgets('Check answer shows a notice, keeps the pick, tries again', (
      tester,
    ) async {
      final attempts = await openQuestion(tester);
      attempts.fail = true;
      await answer(tester, rightOption);
      expect(find.text(QuestionScreen.checkFailure), findsOneWidget);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(optionState(tester, rightOption), _picked);
      expect(isEnabled(tester, 'Check answer'), isTrue);
      expect(attempts.recorded, isEmpty);
      attempts.fail = false;
      await tapAndSettle(tester, button('Check answer'));
      expect(find.text(QuestionScreen.checkFailure), findsNothing);
      expect(find.byType(AppAlert), findsNothing);
      expect(find.text('Correct!'), findsOneWidget);
      expect(attempts.recorded, hasLength(1));
    });

    testWidgets('a failed reveal keeps the sheet, with a notice', (
      tester,
    ) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      attempts.fail = true;
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(_sheet(), findsOneWidget);
      expect(find.text(WrongAnswerSheet.failedTitle), findsOneWidget);
      expect(isEnabled(tester, 'Try again'), isTrue);
      expect(isEnabled(tester, 'Reveal answer & comments'), isTrue);
      attempts.fail = false;
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(_sheet(), findsNothing);
      expect(
        find.textContaining('Correct answer: Central Processing Unit.'),
        findsOne,
      );
      expect(find.text('Class discussion (13)'), findsOneWidget);
    });

    testWidgets('Try again still works after a failed reveal', (tester) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      attempts.fail = true;
      await tapAndSettle(tester, button('Reveal answer & comments'));
      await tapAndSettle(tester, button('Try again'));
      expect(_sheet(), findsNothing);
      expect(_states(tester), everyElement(_idle));
    });
  });

  group('double taps', () {
    testWidgets('Check answer records once', (tester) async {
      final attempts = await openQuestion(tester);
      await tapAndSettle(tester, option(rightOption));
      attempts.gate = Completer<void>();
      await tester.tap(button('Check answer'));
      await tester.pump();
      expect(isEnabled(tester, 'Check answer'), isFalse);
      await tester.tap(button('Check answer'), warnIfMissed: false);
      // The options wait too: a pick during the save changes nothing.
      await tester.tap(option(wrongOption), warnIfMissed: false);
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(attempts.recorded, hasLength(1));
      expect(attempts.recorded.single.chosenIndex, 1);
    });

    testWidgets('Reveal answer & comments records once', (tester) async {
      final attempts = await openQuestion(tester);
      await answer(tester, wrongOption);
      attempts.gate = Completer<void>();
      await tester.tap(button('Reveal answer & comments'));
      await tester.pump();
      expect(isEnabled(tester, 'Reveal answer & comments'), isFalse);
      expect(isEnabled(tester, 'Try again'), isFalse);
      await tester.tap(button('Reveal answer & comments'), warnIfMissed: false);
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(attempts.recorded.where((a) => a.wasRevealed), hasLength(1));
      expect(_sheet(), findsNothing);
    });
  });

  group('leaving', () {
    testWidgets('Back asks first, then leaves for where it was opened', (
      tester,
    ) async {
      await openQuestion(tester);
      await tapAndSettle(tester, find.byIcon(AppIcons.chevronLeft));
      expect(find.text(QuestionScreen.leaveTitle), findsOneWidget);
      expect(find.text(QuestionScreen.leaveScoredBody), findsOneWidget);

      // Stay keeps the run where it was.
      await tapAndSettle(tester, find.byKey(LeaveGameSheet.stayKey));
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(find.text('Question 1 of 20'), findsOneWidget);
      expect(location(tester), Routes.question(runId));

      await tapAndSettle(tester, find.byIcon(AppIcons.chevronLeft));
      await tapAndSettle(tester, find.byKey(LeaveGameSheet.leaveKey));
      expect(location(tester), Routes.home);
      expect(find.byType(QuestionScreen), findsNothing);
    });

    testWidgets('the system Back asks too', (tester) async {
      await openQuestion(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsOneWidget);
      expect(location(tester), Routes.question(runId));
      await tapAndSettle(tester, find.byKey(LeaveGameSheet.leaveKey));
      expect(location(tester), Routes.home);
    });

    testWidgets('a run opened from a link goes back to Play', (tester) async {
      await openQuestion(tester, deepLink: true);
      expect(location(tester), Routes.question(runId));
      await tapAndSettle(tester, find.byIcon(AppIcons.chevronLeft));
      await tapAndSettle(tester, find.byKey(LeaveGameSheet.leaveKey));
      expect(location(tester), Routes.play);
    });

    test('the sheet says what leaving costs, by the kind of run', () {
      expect(
        QuestionScreen.leaveBodyOf(AttemptKind.game),
        QuestionScreen.leaveScoredBody,
      );
      expect(
        QuestionScreen.leaveBodyOf(AttemptKind.assigned),
        QuestionScreen.leaveAssignedBody,
      );
      for (final kind in [AttemptKind.generated, AttemptKind.mistakePractice]) {
        expect(
          QuestionScreen.leaveBodyOf(kind),
          QuestionScreen.leavePracticeBody,
        );
      }
    });

    testWidgets('leaving while an answer saves does not throw', (tester) async {
      final attempts = await openQuestion(tester);
      await tapAndSettle(tester, option(rightOption));
      attempts.gate = Completer<void>();
      await tester.tap(button('Check answer'));
      await tester.pump();
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
      await tester.pumpAndSettle();
      attempts.gate!.complete();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
      expect(attempts.recorded, hasLength(1), reason: 'saved all the same');
      expect(tester.takeException(), isNull);
    });

    // A sheet that was popped would come back (the screen shows the sheet of
    // the state the run is in), so these look at the sheet while the gesture
    // is under way, not after the screen has settled.
    testWidgets(
      'the wrong-answer sheet needs a choice: no back, scrim or drag',
      (tester) async {
        await openQuestion(tester);
        await answer(tester, wrongOption);
        final top = tester.getTopLeft(_sheet()).dy;
        double now() => tester.getTopLeft(_sheet()).dy;

        // The system back key.
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 120));
        expect(now(), top, reason: 'back does not close the sheet');
        expect(location(tester), Routes.question(runId));

        // A tap on the scrim.
        await tester.tapAt(const Offset(20, 60));
        await tester.pump(const Duration(milliseconds: 120));
        expect(now(), top, reason: 'the scrim does not close the sheet');

        // A drag down: the sheet does not follow the finger.
        final drag = await tester.startGesture(
          tester.getCenter(find.text('Not quite!')),
        );
        await drag.moveBy(const Offset(0, 120));
        await tester.pump();
        expect(now(), top, reason: 'the sheet cannot be dragged');
        await drag.up();
        await tester.pumpAndSettle();

        expect(_sheet(), findsOneWidget);
        expect(_fullHearts(tester), 4);
      },
    );

    testWidgets('the out-of-hearts sheet cannot be dismissed either', (
      tester,
    ) async {
      await openQuestion(
        tester,
        attempts: QuestionAttempts(newAttempt(hearts: 1)),
      );
      await answer(tester, wrongOption);
      final sheet = find.byType(OutOfHeartsSheet);
      final top = tester.getTopLeft(sheet).dy;
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.getTopLeft(sheet).dy, top, reason: 'back');
      await tester.tapAt(const Offset(20, 60));
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.getTopLeft(sheet).dy, top, reason: 'the scrim');
      final drag = await tester.startGesture(
        tester.getCenter(find.text('Out of hearts')),
      );
      await drag.moveBy(const Offset(0, 120));
      await tester.pump();
      expect(tester.getTopLeft(sheet).dy, top, reason: 'a drag');
      await drag.up();
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
    });
  });

  group('the class discussion', () {
    Comment comment(int n, {Set<CommentTag> tags = const {}}) => Comment(
      id: 'c$n',
      questionId: 'q',
      authorId: 'u$n',
      authorName: 'Student $n',
      authorMeta: 'BSIT - II',
      postedAt: DateTime(2026, 11, 24, 18),
      body: 'Comment $n.',
      helpfulCount: n,
      tags: tags,
    );

    Future<QuestionComments> reveal(
      WidgetTester tester,
      QuestionComments comments,
    ) async {
      await openQuestion(tester, comments: comments);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      return comments;
    }

    /// The sheet, and what is in it.
    Finder sheet() => find.byType(DiscussionSheet);
    Finder inSheet(Finder finder) =>
        find.descendant(of: sheet(), matching: finder);

    /// The preview's tile for [id].
    QuestionCommentTile preview(WidgetTester tester, String id) =>
        tester.widget<QuestionCommentTile>(find.byKey(ValueKey('comment-$id')));

    bool composerFocused(WidgetTester tester) => tester
        .widget<EditableText>(inSheet(find.byType(EditableText)))
        .focusNode
        .hasFocus;

    Future<void> closeSheet(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    testWidgets('shows the count and the first two comments', (tester) async {
      await reveal(
        tester,
        QuestionComments([for (var i = 1; i <= 5; i++) comment(i)]),
      );
      expect(find.text('Class discussion (5)'), findsOneWidget);
      expect(find.text('View all'), findsOneWidget);
      expect(find.byType(QuestionCommentTile), findsNWidgets(2));
      expect(find.text('Student 1'), findsOneWidget);
      expect(find.text('Student 2'), findsOneWidget);
      expect(find.text('Student 3'), findsNothing);
      expect(find.text('1 hr ago'), findsNWidgets(2));
      expect(sheet(), findsNothing);
    });

    testWidgets('nothing shows while the comments load', (tester) async {
      final comments = QuestionComments([comment(1)])..gate = Completer<void>();
      await reveal(tester, comments);
      expect(find.textContaining('Class discussion'), findsNothing);
      expect(find.byType(QuestionCommentTile), findsNothing);
      expect(button('Next question'), findsOneWidget);
      comments.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Class discussion (1)'), findsOneWidget);
    });

    testWidgets('no comments says so and offers Add a comment', (tester) async {
      await reveal(tester, QuestionComments([]));
      expect(find.text('Class discussion (0)'), findsOneWidget);
      expect(find.text('View all'), findsNothing);
      expect(
        find.text('No comments yet. Be the first to explain this one.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Add a comment'));
      expect(sheet(), findsOneWidget);
      expect(inSheet(find.text('No comments yet')), findsOneWidget);
      expect(inSheet(find.text('0 comments')), findsOneWidget);
    });

    testWidgets('comments that fail to load can be loaded again', (
      tester,
    ) async {
      final comments = QuestionComments([comment(1)])..fail = true;
      await reveal(tester, comments);
      expect(find.text('Class discussion'), findsOneWidget);
      expect(find.text("Couldn't load the class discussion."), findsOneWidget);
      expect(find.byType(QuestionCommentTile), findsNothing);
      comments.fail = false;
      await tapAndSettle(tester, find.text('Try again'));
      expect(find.text('Class discussion (1)'), findsOneWidget);
      expect(find.text("Couldn't load the class discussion."), findsNothing);
      expect(find.byType(QuestionCommentTile), findsOneWidget);
    });

    testWidgets('View all opens the discussion sheet, with every comment', (
      tester,
    ) async {
      await reveal(
        tester,
        QuestionComments([for (var i = 1; i <= 5; i++) comment(i)]),
      );
      await tapAndSettle(tester, find.text('View all'));
      expect(sheet(), findsOneWidget);
      expect(find.byType(ComingSoonScreen), findsNothing);
      expect(inSheet(find.text('Class discussion')), findsOneWidget);
      expect(inSheet(find.text('5 comments')), findsOneWidget);
      expect(inSheet(find.byType(QuestionCommentTile)), findsNWidgets(5));
      // The question is still behind the sheet.
      expect(location(tester), Routes.question(runId));
      expect(find.text('Class discussion (5)'), findsOneWidget);
      expect(find.text('Question 1 of 20'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(inSheet(find.byType(EditableText)))
            .focusNode,
        isNotNull,
      );
      expect(composerFocused(tester), isFalse);
    });

    testWidgets('Reply opens the sheet with the composer focused', (
      tester,
    ) async {
      await reveal(tester, QuestionComments([comment(1), comment(2)]));
      await tapAndSettle(tester, find.text('Reply').first);
      expect(sheet(), findsOneWidget);
      expect(composerFocused(tester), isTrue);
      expect(find.byType(ComingSoonScreen), findsNothing);
    });

    testWidgets('Helpful marks the comment on the spot, with no sheet', (
      tester,
    ) async {
      final comments = await reveal(
        tester,
        QuestionComments([comment(1), comment(2)]),
      );
      await tapAndSettle(tester, find.text('Helpful · 1'));
      expect(sheet(), findsNothing);
      expect(comments.marked, ['c1']);
      expect(preview(tester, 'c1').comment.helpfulCount, 2);
      expect(preview(tester, 'c1').helpfulMarked, isTrue);
      expect(preview(tester, 'c2').helpfulMarked, isFalse);
      // Once only.
      await tapAndSettle(tester, find.text('Helpful · 2').first);
      expect(comments.marked, ['c1']);
    });

    testWidgets('a failed Helpful says so under the header, and tries again', (
      tester,
    ) async {
      final comments = await reveal(
        tester,
        QuestionComments([comment(1), comment(2)])..failHelpful = true,
      );
      await tapAndSettle(tester, find.text('Helpful · 1'));
      expect(find.text(QuestionDiscussion.markFailedNote), findsOneWidget);
      expect(preview(tester, 'c1').comment.helpfulCount, 1);
      expect(preview(tester, 'c1').helpfulMarked, isFalse);
      comments.failHelpful = false;
      await tapAndSettle(tester, find.text('Helpful · 1'));
      expect(find.text(QuestionDiscussion.markFailedNote), findsNothing);
      expect(preview(tester, 'c1').comment.helpfulCount, 2);
    });

    testWidgets('a comment posted in the sheet shows in the preview when it '
        'closes', (tester) async {
      final comments = await reveal(
        tester,
        QuestionComments([comment(1), comment(2), comment(3)]),
      );
      await tapAndSettle(tester, find.text('View all'));
      await tester.enterText(
        inSheet(find.byType(EditableText)),
        'My explanation',
      );
      await tester.pump();
      await tapAndSettle(tester, find.byKey(DiscussionComposer.sendKey));
      expect(comments.posted, ['My explanation']);
      expect(inSheet(find.text('4 comments')), findsOneWidget);
      expect(
        tester
            .widgetList<QuestionCommentTile>(
              inSheet(find.byType(QuestionCommentTile)),
            )
            .first
            .comment
            .body,
        'My explanation',
      );

      await closeSheet(tester);
      expect(sheet(), findsNothing);
      expect(find.text('Class discussion (4)'), findsOneWidget);
      final tiles = tester.widgetList<QuestionCommentTile>(
        find.byType(QuestionCommentTile),
      );
      expect(
        [for (final t in tiles) t.comment.body],
        ['My explanation', 'Comment 1.'],
      );
    });

    testWidgets('a mark in the sheet shows in the preview when it closes', (
      tester,
    ) async {
      final comments = await reveal(
        tester,
        QuestionComments([comment(1), comment(2), comment(3)]),
      );
      await tapAndSettle(tester, find.text('View all'));
      await tapAndSettle(tester, inSheet(find.text('Helpful · 2')));
      expect(comments.marked, ['c2']);
      expect(
        inSheet(find.text('Helpful · 3')).evaluate().length,
        greaterThan(0),
      );
      await closeSheet(tester);
      expect(preview(tester, 'c2').comment.helpfulCount, 3);
      expect(preview(tester, 'c2').helpfulMarked, isTrue);
      expect(preview(tester, 'c1').helpfulMarked, isFalse);
    });

    testWidgets('closing the sheet while a comment posts still shows it', (
      tester,
    ) async {
      final gate = Completer<void>();
      final comments = await reveal(
        tester,
        QuestionComments([comment(1), comment(2)]),
      );
      comments.postGate = gate;
      await tapAndSettle(tester, find.text('Reply').first);
      await tester.enterText(inSheet(find.byType(EditableText)), 'Hello');
      await tester.pump();
      await tester.tap(find.byKey(DiscussionComposer.sendKey));
      await tester.pump();
      await closeSheet(tester);
      expect(find.text('Class discussion (2)'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Class discussion (3)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Report in the preview opens its own coming-soon page', (
      tester,
    ) async {
      await reveal(tester, QuestionComments([comment(1)]));
      await tapAndSettle(tester, find.text('Report'));
      expect(location(tester), Routes.reportComment(comment(1).id));
      expect(
        find.descendant(
          of: find.byType(ComingSoonScreen),
          matching: find.text(QuestionScreen.reportTitle),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Report in the sheet opens the page over the sheet, and Back '
        'returns to the sheet', (tester) async {
      await reveal(tester, QuestionComments([comment(1), comment(2)]));
      await tapAndSettle(tester, find.text('View all'));
      await tapAndSettle(tester, inSheet(find.text('Report')).last);
      expect(location(tester), Routes.reportComment('c2'));
      final page = find.byType(ComingSoonScreen);
      expect(page, findsOneWidget);
      expect(
        find.descendant(
          of: page,
          matching: find.text(QuestionScreen.reportTitle),
        ),
        findsOneWidget,
      );
      expect(page.hitTestable(), findsOneWidget, reason: 'the page is on top');
      expect(sheet().hitTestable(), findsNothing);

      await tapAndSettle(
        tester,
        find.descendant(of: page, matching: find.byIcon(AppIcons.chevronLeft)),
      );
      expect(location(tester), Routes.question(runId));
      expect(find.byType(ComingSoonScreen), findsNothing);
      expect(sheet(), findsOneWidget);
      expect(sheet().hitTestable(), findsOneWidget);
    });

    testWidgets('a double tap on View all opens one sheet', (tester) async {
      await reveal(tester, QuestionComments([comment(1), comment(2)]));
      await tester.tap(find.text('View all'));
      await tester.tap(find.text('View all'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sheet(), findsOneWidget);
      await closeSheet(tester);
      expect(sheet(), findsNothing);
      expect(find.text('Question 1 of 20'), findsOneWidget);
    });

    testWidgets('after the sheet the question goes on as before', (
      tester,
    ) async {
      final attempts = await openQuestion(
        tester,
        comments: QuestionComments([comment(1), comment(2)]),
      );
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      await tapAndSettle(tester, find.text('View all'));
      await tester.tapAt(const Offset(20, 40));
      await tester.pumpAndSettle();
      expect(sheet(), findsNothing);
      expect(_sheet(), findsNothing, reason: 'no wrong-answer sheet either');
      expect(button('Next question'), findsOneWidget);
      await tapAndSettle(tester, button('Next question'));
      expect(find.text('Question 2 of 20'), findsOneWidget);
      expect(attempts.recorded, hasLength(2));
    });

    testWidgets('the sheet is not offered without "Student comments"', (
      tester,
    ) async {
      await openQuestion(
        tester,
        comments: QuestionComments([comment(1)]),
        attempts: QuestionAttempts(
          newAttempt(settings: const GameSettings(showComments: false)),
        ),
      );
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(find.text('View all'), findsNothing);
      expect(sheet(), findsNothing);
    });
  });

  group('layout', () {
    const longText =
        'A deliberately long sentence that has to wrap over several lines on '
        'a small screen at a large text size, like the longest real ones';

    Question long(int n, {String? sourceLabel}) => Question(
      id: 'long-$n',
      prompt: '$longText?',
      category: 'Understanding the Self, Society and the Modern World',
      options: [
        for (final w in ['first', 'second', 'third', 'fourth'])
          'The $w answer, $longText',
      ],
      correctIndex: 1,
      explanation: 'The second one is right. $longText.',
      sourceLabel: 'Based on your Week 1: Computer Basics Reviewer, $longText',
    );

    Comment longComment(int n) => Comment(
      id: 'c$n',
      questionId: 'q',
      authorId: 'u$n',
      authorName: 'A student with a very long name indeed $n',
      authorMeta: 'Bachelor of Science in Information Technology - II',
      postedAt: DateTime(2026, 11, 20),
      body: '$longText. $longText. $longText.',
      helpfulCount: 1234,
      tags: const {CommentTag.mostHelpful, CommentTag.creator},
    );

    for (final size in questionSizes) {
      for (final scale in [1.0, questionLargeText]) {
        testWidgets('no overflow at $size, text x$scale, in every state', (
          tester,
        ) async {
          // Three hearts: the last wrong answer ends the run.
          await openQuestion(
            tester,
            size: size,
            textScale: scale,
            attempts: QuestionAttempts(newAttempt(hearts: 3, total: 4)),
            questions: [
              long(1),
              long(2),
              identification(3, answer: longText),
              long(4),
            ],
            quizTitle: longText,
            comments: QuestionComments([longComment(1), longComment(2)]),
          );
          void noOverflow(String state) =>
              expect(tester.takeException(), isNull, reason: state);

          noOverflow('answering');
          await answer(tester, 'The first answer, $longText');
          noOverflow('wrong answer sheet');
          expect(_sheet(), findsOneWidget);
          await tapAndSettle(tester, button('Reveal answer & comments'));
          noOverflow('revealed with the discussion');
          expect(find.byType(QuestionCommentTile), findsNWidgets(2));
          await tapAndSettle(tester, find.text('View all'));
          noOverflow('discussion sheet');
          expect(find.byType(DiscussionSheet), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tapAndSettle(tester, find.text('Reply').first);
          noOverflow('discussion sheet for a reply');
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(DiscussionSheet), findsNothing);
          await tapAndSettle(tester, button('Next question'));

          await answer(tester, 'The second answer, $longText');
          noOverflow('correct');
          expect(find.text('Correct!'), findsOneWidget);
          await tapAndSettle(tester, button('Next question'));

          noOverflow('typed question');
          await tester.enterText(find.byType(AppAnswerField), longText);
          await tester.pump();
          await tester.enterText(find.byType(AppAnswerField), 'RAM');
          await tester.pump();
          await tapAndSettle(tester, button('Check answer'));
          noOverflow('typed wrong answer sheet');
          await tapAndSettle(tester, button('Try again'));
          await tester.enterText(find.byType(AppAnswerField), longText);
          await tester.pump();
          await tapAndSettle(tester, button('Check answer'));
          noOverflow('typed correct');
          await tapAndSettle(tester, button('Next question'));

          await answer(tester, 'The first answer, $longText');
          noOverflow('out of hearts sheet');
          expect(find.byType(OutOfHeartsSheet), findsOneWidget);
        });
      }
    }

    testWidgets('the feedback card is scrolled into view on a small screen', (
      tester,
    ) async {
      await openQuestion(
        tester,
        size: const Size(360, 640),
        questions: [long(1), long(2)],
      );
      await answer(tester, 'The second answer, $longText');
      final footerTop = tester.getTopLeft(find.byType(QuestionFooter)).dy;
      final card = tester.getRect(find.byType(AppFeedbackCard));
      expect(card.bottom, lessThanOrEqualTo(footerTop));
      expect(card.top, greaterThanOrEqualTo(0));
    });
  });

  group('a generated quiz (QS1, QF1, QF2)', () {
    Future<QuestionAttempts> openGenerated(
      WidgetTester tester, {
      List<Question>? questions,
    }) => openQuestion(
      tester,
      attempts: QuestionAttempts(newAttempt(kind: AttemptKind.generated)),
      questions: questions,
    );

    testWidgets('says AI-generated, has no hearts and waits for a tap', (
      tester,
    ) async {
      await openGenerated(tester);
      expect(find.text('Question 1 of 20'), findsOneWidget);
      expect(find.text('AI-generated'), findsOneWidget);
      expect(find.text('Reviewer Quest'), findsNothing);
      expect(find.byType(QuestionHearts), findsNothing);
      expect(button('Tap an answer above'), findsOneWidget);
      expect(isEnabled(tester, 'Tap an answer above'), isFalse);
      expect(button('Check answer'), findsNothing);
    });

    testWidgets('a tap on the right option checks it: Correct!', (
      tester,
    ) async {
      final attempts = await openGenerated(tester);
      await tapAndSettle(tester, option(rightOption));
      expect(attempts.recorded.single.isCorrect, isTrue);
      expect(find.text('Correct!'), findsOneWidget);
      expect(optionState(tester, rightOption), _right);
      expect(button('Next question'), findsOneWidget);
    });

    testWidgets('a wrong tap shows the answer at once, no sheet, no heart', (
      tester,
    ) async {
      final attempts = await openGenerated(tester);
      await tapAndSettle(tester, option(wrongOption));
      expect(_sheet(), findsNothing);
      expect(find.text('Not quite'), findsOneWidget);
      expect(optionState(tester, wrongOption), _wrong);
      expect(optionState(tester, rightOption), AppAnswerOptionState.revealed);
      expect(attempts.recorded.last.wasRevealed, isTrue);
      expect(attempts.attempt.heartsLeft, Attempt.maxHearts);
      expect(find.text('Class discussion (13)'), findsNothing);
      expect(button('Next question'), findsOneWidget);
    });

    testWidgets('the last question offers See results', (tester) async {
      await openGenerated(tester, questions: [designQuestion]);
      await tapAndSettle(tester, option(rightOption));
      expect(button('See results'), findsOneWidget);
      expect(button('Finish quiz'), findsNothing);
    });

    testWidgets('a failed tap check turns the button into Check answer', (
      tester,
    ) async {
      final attempts = await openGenerated(tester);
      attempts.fail = true;
      await tapAndSettle(tester, option(rightOption));
      expect(find.text(QuestionScreen.checkFailure), findsOneWidget);
      expect(isEnabled(tester, 'Check answer'), isTrue);
      attempts.fail = false;
      await tapAndSettle(tester, button('Check answer'));
      expect(find.text('Correct!'), findsOneWidget);
    });
  });

  group('mistake practice (QS4, QF5, QF6)', () {
    Future<QuestionAttempts> openPractice(WidgetTester tester) => openQuestion(
      tester,
      attempts: QuestionAttempts(newAttempt(kind: AttemptKind.mistakePractice)),
    );

    testWidgets('is "Practice question 1" with its pill and no hearts', (
      tester,
    ) async {
      await openPractice(tester);
      expect(find.text('Practice question 1'), findsOneWidget);
      expect(find.text('Question 1 of 20'), findsNothing);
      expect(find.text('Mistake practice'), findsOneWidget);
      expect(find.byType(QuestionHearts), findsNothing);
      expect(isEnabled(tester, 'Check answer'), isFalse);
    });

    testWidgets('Check answer, then Continue practice', (tester) async {
      await openPractice(tester);
      await tapAndSettle(tester, option(rightOption));
      expect(find.text('Correct!'), findsNothing, reason: 'waits for Check');
      await answer(tester, rightOption);
      expect(find.text('Correct!'), findsOneWidget);
      expect(button('Continue practice'), findsOneWidget);
      await tapAndSettle(tester, button('Continue practice'));
      expect(find.text('Practice question 2'), findsOneWidget);
    });

    testWidgets('a wrong answer shows it at once, without the sheet', (
      tester,
    ) async {
      final attempts = await openPractice(tester);
      await answer(tester, wrongOption);
      expect(_sheet(), findsNothing);
      expect(find.text('Not quite'), findsOneWidget);
      expect(attempts.attempt.heartsLeft, Attempt.maxHearts);
      expect(button('Continue practice'), findsOneWidget);
    });
  });

  group('a reader quiz (RQ1, RQ2, RQ3)', () {
    Future<QuestionAttempts> openReaderQuiz(
      WidgetTester tester, {
      bool deepLink = false,
    }) => openQuestion(
      tester,
      attempts: QuestionAttempts(
        newAttempt(kind: AttemptKind.readerQuiz, total: 1),
      ),
      questions: [designQuestion],
      deepLink: deepLink,
    );

    testWidgets('is "Quick practice": the bar alone, waiting for a tap', (
      tester,
    ) async {
      await openReaderQuiz(tester);
      expect(find.text('Quick practice'), findsOneWidget);
      expect(find.text('Question 1 of 1'), findsNothing);
      expect(find.text('AI-generated'), findsNothing, reason: 'no pills');
      expect(find.text('Multiple choice'), findsNothing);
      expect(find.byType(QuestionHearts), findsNothing);
      expect(find.byType(AppProgressBar), findsOneWidget);
      expect(isEnabled(tester, 'Tap an answer above'), isFalse);
    });

    testWidgets('a tap checks it; Back to reader returns under it', (
      tester,
    ) async {
      final attempts = await openReaderQuiz(tester);
      await tapAndSettle(tester, option(rightOption));
      expect(attempts.recorded.single.isCorrect, isTrue);
      expect(find.text('Correct!'), findsOneWidget);
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        1,
        reason: 'the one question is done (INC-66)',
      );
      await tapAndSettle(tester, button('Back to reader'));
      expect(attempts.finishes, 1);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(find.byType(QuizResultsScreen), findsNothing);
      expect(location(tester), Routes.home, reason: 'the page under the run');
    });

    testWidgets('Back leaves at once, without asking', (tester) async {
      await openReaderQuiz(tester);
      await tapAndSettle(tester, find.byIcon(AppIcons.chevronLeft));
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(location(tester), Routes.home);
    });

    testWidgets('a wrong tap shows the answer at once, no sheet', (
      tester,
    ) async {
      final attempts = await openReaderQuiz(tester);
      await tapAndSettle(tester, option(wrongOption));
      expect(_sheet(), findsNothing);
      expect(find.text('Not quite'), findsOneWidget);
      expect(optionState(tester, wrongOption), _wrong);
      expect(optionState(tester, rightOption), AppAnswerOptionState.revealed);
      expect(attempts.recorded.last.wasRevealed, isTrue);
      expect(find.text('Class discussion (13)'), findsNothing);
      expect(button('Back to reader'), findsOneWidget);
    });

    testWidgets('after a deep link, the end pops to Play, with no results', (
      tester,
    ) async {
      await openReaderQuiz(tester, deepLink: true);
      await tapAndSettle(tester, option(rightOption));
      await tapAndSettle(tester, button('Back to reader'));
      expect(location(tester), Routes.play);
      expect(find.byType(QuizResultsScreen), findsNothing);
    });
  });

  group('an assigned quiz (AQ1-AQ4)', () {
    const q1Pick = 'Reduce repeated data';
    const q2Pick = 'Use a list of values in each cell';
    const q2Right = 'Store one value in each cell';

    Future<QuestionAttempts> openAssigned(
      WidgetTester tester, {
      List<AnswerRecord> answers = const [],
    }) => openQuestion(
      tester,
      attempts: QuestionAttempts(
        newAttempt(
          kind: AttemptKind.assigned,
          quizId: normalizationQuizId,
          total: 2,
          answers: answers,
        ),
      ),
      questions: sampleNormalizationQuestions,
      quizTitle: 'Quiz 4: Normalization',
    );

    /// Both sample questions answered: [q1Pick] right, [q2Pick] wrong.
    final answeredBoth = [
      AnswerRecord(
        questionId: sampleNormalizationQuestions[0].id,
        chosenIndex: 0,
        isCorrect: true,
      ),
      AnswerRecord(
        questionId: sampleNormalizationQuestions[1].id,
        chosenIndex: 0,
        isCorrect: false,
      ),
    ];

    testWidgets('is "Sample question 1 of 2", waiting for a tap', (
      tester,
    ) async {
      await openAssigned(tester);
      expect(find.text('Sample question 1 of 2'), findsOneWidget);
      expect(find.text('Assigned quiz'), findsOneWidget);
      expect(find.byIcon(AppIcons.swords), findsOneWidget);
      expect(find.text('ITE13 · NORMALIZATION · DEMO ONLY'), findsOneWidget);
      expect(find.byType(QuestionHearts), findsNothing);
      expect(isEnabled(tester, 'Tap one answer to continue'), isFalse);
    });

    testWidgets('a tap records the pick and goes on, with no feedback', (
      tester,
    ) async {
      final attempts = await openAssigned(tester);
      await tapAndSettle(tester, option(q1Pick));
      expect(attempts.recorded.single.chosenIndex, 0);
      expect(find.text('Sample question 2 of 2'), findsOneWidget);
      expect(find.text('Correct!'), findsNothing);
      expect(find.byType(AppFeedbackCard), findsNothing);
      expect(optionState(tester, q2Pick), _idle);

      // A wrong pick shows nothing either; the last one opens the review.
      await tapAndSettle(tester, option(q2Pick));
      expect(attempts.recorded.last.isCorrect, isFalse);
      expect(find.text('Not quite'), findsNothing);
      expect(find.byType(AssignedReview), findsOneWidget);
      expect(find.text('Review attempt'), findsOneWidget);
      expect(
        find.text(
          'You answered 2 of 2 sample questions. '
          'Submit to see the confirmation.',
        ),
        findsOneWidget,
      );
      expect(find.text('ITE13 · 2 sample questions'), findsOneWidget);
      expect(attempts.finishes, 0, reason: 'not submitted yet');
    });

    testWidgets('Back steps to the question before, showing its pick', (
      tester,
    ) async {
      await openAssigned(tester, answers: answeredBoth);
      expect(find.byType(AssignedReview), findsOneWidget);

      await tapAndSettle(tester, find.bySemanticsLabel('Back'));
      expect(find.text('Sample question 2 of 2'), findsOneWidget);
      expect(optionState(tester, q2Pick), _picked);

      await tapAndSettle(tester, find.bySemanticsLabel('Back'));
      expect(find.text('Sample question 1 of 2'), findsOneWidget);
      expect(optionState(tester, q1Pick), _picked);

      // From question 1, Back asks, then leaves the run.
      await tapAndSettle(tester, find.bySemanticsLabel('Back'));
      expect(find.text(QuestionScreen.leaveAssignedBody), findsOneWidget);
      await tapAndSettle(tester, find.byKey(LeaveGameSheet.leaveKey));
      expect(find.byType(QuestionScreen), findsNothing);
      expect(location(tester), Routes.home);
    });

    testWidgets('Review from question 1 goes over the answers again', (
      tester,
    ) async {
      final attempts = await openAssigned(tester, answers: answeredBoth);
      await tapAndSettle(tester, button(AssignedReview.reviewLabel));
      expect(find.text('Sample question 1 of 2'), findsOneWidget);
      expect(optionState(tester, q1Pick), _picked);

      await tapAndSettle(tester, option(q1Pick));
      expect(optionState(tester, q2Pick), _picked);
      // A new pick replaces the old one.
      await tapAndSettle(tester, option(q2Right));
      expect(attempts.recorded.last.chosenIndex, 1);
      expect(attempts.recorded.last.isCorrect, isTrue);
      expect(find.byType(AssignedReview), findsOneWidget);
    });

    testWidgets('Submit ends the run on the submission page (AQ4)', (
      tester,
    ) async {
      final attempts = await openAssigned(tester, answers: answeredBoth);
      await tapAndSettle(tester, button(AssignedReview.submitLabel));
      expect(attempts.finishes, 1);
      // The results replace the run (their page: assigned_quiz_test).
      expect(find.byType(QuestionScreen), findsNothing);
      expect(find.byType(QuizResultsScreen), findsOneWidget);
      expect(location(tester), Routes.quizResults(runId));
    });

    testWidgets('a failed submit says so and tries again', (tester) async {
      final attempts = await openAssigned(tester, answers: answeredBoth);
      attempts.fail = true;
      await tapAndSettle(tester, button(AssignedReview.submitLabel));
      expect(find.text(AssignedReview.failureTitle), findsOneWidget);
      expect(find.byType(AssignedReview), findsOneWidget);

      attempts.fail = false;
      await tapAndSettle(tester, button(AssignedReview.submitLabel));
      expect(find.byType(QuizResultsScreen), findsOneWidget);
    });

    testWidgets('a failed save keeps the question, then Check retries', (
      tester,
    ) async {
      final attempts = await openAssigned(tester);
      attempts.fail = true;
      await tapAndSettle(tester, option(q1Pick));
      expect(find.text(QuestionScreen.saveFailure), findsOneWidget);
      expect(find.text('Sample question 1 of 2'), findsOneWidget);
      attempts.fail = false;
      await tapAndSettle(tester, button('Check answer'));
      expect(find.text('Sample question 2 of 2'), findsOneWidget);
    });

    testWidgets('the review fits 360 wide with large text', (tester) async {
      await openQuestion(
        tester,
        attempts: QuestionAttempts(
          newAttempt(
            kind: AttemptKind.assigned,
            quizId: normalizationQuizId,
            total: 2,
            answers: answeredBoth,
          ),
        ),
        questions: sampleNormalizationQuestions,
        quizTitle: 'Quiz 4: Normalization',
        size: const Size(360, 640),
        textScale: questionLargeText,
      );
      expect(find.byType(AssignedReview), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('semantics', () {
    testWidgets('the title, the progress and the hearts are read once', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(find.bySemanticsLabel('Question 1 of 20'), findsOneWidget);
      expect(find.bySemanticsLabel('4 of 5 hearts left'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.byType(AppProgressBar))
            .getSemanticsData()
            .value,
        '5%',
        reason: 'the revealed question counts as done (INC-66)',
      );
      expect(
        tester
            .getSemantics(find.byType(AppProgressBar))
            .getSemanticsData()
            .label,
        'Quiz progress',
      );
      handle.dispose();
    });

    testWidgets('the options say how the answer went', (tester) async {
      final handle = tester.ensureSemantics();
      await openQuestion(tester);
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(
        find.bySemanticsLabel('Monitor, your answer, incorrect'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Central Processing Unit, correct answer'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('the sheet is announced with its heading', (tester) async {
      final handle = tester.ensureSemantics();
      await openQuestion(tester);
      await answer(tester, wrongOption);
      final heading = tester
          .getSemantics(find.text('Not quite!'))
          .getSemanticsData();
      expect(heading.flagsCollection.isHeader, isTrue);
      handle.dispose();
    });
  });

  group('on the real fakes', () {
    testWidgets('a run plays through: wrong, reveal, next', (tester) async {
      useQuestionSize(tester, const Size(428, 926));
      await pumpHome(tester);
      final attempt = await container(tester)
          .read(attemptRepositoryProvider)
          .startAttempt(
            quizId: 'intro-computing',
            mode: GameMode.reviewerQuest,
            settings: const GameSettings(),
          );
      unawaited(router(tester).push(Routes.question(attempt.id)));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 20'), findsOneWidget);
      await answer(tester, wrongOption);
      expect(_sheet(), findsOneWidget);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      // The fake discussion has 13 comments on this question.
      expect(find.text('Class discussion (13)'), findsOneWidget);
      await tapAndSettle(tester, button('Next question'));
      expect(find.text('Question 2 of 20'), findsOneWidget);
      final saved = await container(
        tester,
      ).read(attemptRepositoryProvider).fetchAttempt(attempt.id);
      expect(saved.answers, hasLength(1));
      expect(saved.answers.single.wasRevealed, isTrue);
      expect(saved.heartsLeft, 4);
    });

    testWidgets('the discussion sheet reads, posts and marks, and the preview '
        'follows', (tester) async {
      useQuestionSize(tester, const Size(428, 926));
      await pumpHome(tester);
      final attempt = await container(tester)
          .read(attemptRepositoryProvider)
          .startAttempt(
            quizId: 'intro-computing',
            mode: GameMode.reviewerQuest,
            settings: const GameSettings(),
          );
      unawaited(router(tester).push(Routes.question(attempt.id)));
      await tester.pumpAndSettle();
      await answer(tester, wrongOption);
      await tapAndSettle(tester, button('Reveal answer & comments'));
      expect(find.text('Class discussion (13)'), findsOneWidget);

      await tapAndSettle(tester, find.text('View all'));
      final sheet = find.byType(DiscussionSheet);
      Finder inSheet(Finder finder) =>
          find.descendant(of: sheet, matching: finder);
      expect(inSheet(find.text('13 comments')), findsOneWidget);
      expect(
        inSheet(find.text('Bryan Ramos')).evaluate().length,
        greaterThan(0),
      );
      // The chips filter the real fake's list.
      await tapAndSettle(tester, inSheet(find.text('From creator')));
      expect(
        tester
            .widgetList<QuestionCommentTile>(
              inSheet(find.byType(QuestionCommentTile)),
            )
            .map((t) => t.comment.authorName)
            .toSet(),
        {'Rhea Beye'},
      );
      expect(inSheet(find.text('13 comments')), findsOneWidget);
      await tapAndSettle(tester, inSheet(find.text('All')));

      // Post one.
      await tester.enterText(
        inSheet(find.byType(EditableText)),
        'The CPU runs the programs.',
      );
      await tester.pump();
      await tapAndSettle(tester, find.byKey(DiscussionComposer.sendKey));
      expect(inSheet(find.text('14 comments')), findsOneWidget);
      expect(inSheet(find.text('The CPU runs the programs.')), findsOneWidget);

      // Mark Ara's: 2 becomes 3 (other comments have 2 or 3 as well).
      final ara = find.byKey(const ValueKey('discussion-comment-comment-2'));
      await tapAndSettle(
        tester,
        find.descendant(of: ara, matching: find.text('Helpful · 2')),
      );
      expect(
        find.descendant(of: ara, matching: find.text('Helpful · 3')),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Class discussion (14)'), findsOneWidget);
      expect(find.text('The CPU runs the programs.'), findsOneWidget);
      // The preview's two tiles are the new comment and Bryan's.
      expect(find.byType(QuestionCommentTile), findsNWidgets(2));
      expect(find.text('Bryan Ramos'), findsNWidgets(2));
    });
  });
}
