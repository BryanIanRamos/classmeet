import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_board.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_copy.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_panels.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_question_view.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_results_view.dart';
import 'package:classmeet/features/play/presentation/widgets/your_answer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Semester Rush on screen (D-34): the board, the user's turn, studying
/// along, the steps under the board, the results, the setup that opens
/// it, and the empty and error scenarios.

const _quiz = 'intro-computing';
const _setup = RushSetup(quizId: _quiz);

Future<void> _open(
  WidgetTester tester, {
  RushSetup setup = _setup,
  FakeConfig config = FakeConfig.instant,
  int seed = 7,
  Size size = const Size(428, 926),
  RushPace pace = RushPace.off,
}) async {
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: Routes.semesterRush(setup.quizId, setup.toQuery()),
    overrides: [
      semesterRushRandomProvider.overrideWithValue(Random(seed)),
      semesterRushClockProvider.overrideWithValue(false),
      semesterRushPaceProvider.overrideWithValue(pace),
    ],
  );
  await tester.pump();
}

RushState _state(WidgetTester tester, [RushSetup setup = _setup]) =>
    container(tester).read(semesterRushControllerProvider(setup)).requireValue;

SemesterRushController _ctl(WidgetTester tester, [RushSetup s = _setup]) =>
    container(tester).read(semesterRushControllerProvider(s).notifier);

/// Plays through the controller (right answers, Medium, the first rival,
/// out of the Canteen) until [stop] holds; false when the match ended
/// first.
Future<bool> _playUntil(
  WidgetTester tester,
  bool Function(RushState s) stop,
) async {
  for (var i = 0; i < 3000; i++) {
    final s = _state(tester);
    if (stop(s)) return true;
    if (s.phase == RushPhase.finished) return false;
    final c = _ctl(tester);
    switch (s.phase) {
      case RushPhase.choosing:
        c.choose(RushDifficulty.medium);
      case RushPhase.answering:
        final round = s.ask!.round;
        if (round.isTyped) {
          c.type(round.answer);
          c.submit();
        } else {
          c.answer(round.correctIndex);
        }
      case RushPhase.revealed || RushPhase.event || RushPhase.summary:
        c.next();
      case RushPhase.picking:
        c.pickPlayer(s.match.rivalsOf(RushState.you).first.id);
      case RushPhase.shopping:
        c.leaveCanteen();
      case RushPhase.starting || RushPhase.moving:
        // The board holds a moment; then the match goes on.
        await tester.pump(const Duration(milliseconds: 100));
      case RushPhase.waiting || RushPhase.finished || RushPhase.unplayable:
        break;
    }
    await tester.pump();
  }
  fail('The match did not end');
}

/// Opens a match that reaches [stop], trying seeds in turn.
Future<void> _reach(
  WidgetTester tester,
  bool Function(RushState s) stop, {
  Size size = const Size(428, 926),
}) async {
  for (var seed = 1; seed <= 30; seed++) {
    await _open(tester, seed: seed, size: size);
    if (await _playUntil(tester, stop)) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('No seed reached the state');
}

bool _yourTurn(RushState s) => s.phase == RushPhase.choosing;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a move walks on the board: who, how far, where it stops', (
    tester,
  ) async {
    const pace = RushPace();
    await _open(tester, pace: pace);
    final reached = await _playUntil(
      tester,
      (s) => s.phase == RushPhase.moving && s.walk!.steps > 1,
    );
    expect(reached, isTrue);
    final s = _state(tester);
    final walk = s.walk!;
    expect(find.byType(RushBoardView), findsOneWidget);
    expect(find.byType(RushWalker), findsOneWidget);
    expect(find.byType(RushMovePanel), findsOneWidget);
    expect(find.text(RushCopy.moveTitle(s.match, walk)), findsOneWidget);
    expect(find.text(RushCopy.moveBody(walk)), findsOneWidget);
    await tester.pump(pace.hop);
    expect(find.byKey(RushWalker.countKey), findsOneWidget);
    // The match goes on by itself once the token has stopped.
    await tester.pump(pace.waitOf(walk));
    final after = _state(tester);
    expect(
      after.phase != RushPhase.moving || after.walk!.serial != walk.serial,
      isTrue,
    );
  });

  testWidgets("a classmate's turn starts on the board for a moment", (
    tester,
  ) async {
    const pace = RushPace();
    await _open(tester, pace: pace);
    final reached = await _playUntil(
      tester,
      (s) => s.phase == RushPhase.starting,
    );
    expect(reached, isTrue);
    final s = _state(tester);
    expect(s.isYourTurn, isFalse);
    expect(find.byType(RushBoardView), findsOneWidget);
    expect(find.byType(RushStartPanel), findsOneWidget);
    expect(find.text(RushCopy.turnOf(s.match, s.match.active.id)), findsOne);
    expect(find.text(RushCopy.startBody(s)), findsOneWidget);
    await tester.pump(pace.turnIntro);
    await tester.pump();
    expect(_state(tester).phase, isNot(RushPhase.starting));
  });

  testWidgets('the board with everyone on Enrollment and the standings', (
    tester,
  ) async {
    await _open(tester);
    await tester.pumpAndSettle();
    expect(find.text(RushCopy.title), findsOneWidget);
    expect(find.byType(SemesterRushScreen), findsOneWidget);
    final s = _state(tester);
    if (s.phase == RushPhase.answering) {
      // A classmate goes first: the user answers along.
      expect(find.byType(RushQuestionView), findsOneWidget);
      return;
    }
    expect(find.byType(RushBoardView), findsOneWidget);
    expect(find.byType(RushStandings), findsOneWidget);
    expect(find.text('Round 1 of 8'), findsOneWidget);
    for (final name in ['You', 'Mika', 'Jun', 'Bea']) {
      expect(
        find.descendant(
          of: find.byType(RushStandings),
          matching: find.text(name),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('your turn: pick a difficulty, answer, see everyone', (
    tester,
  ) async {
    await _reach(tester, _yourTurn);
    expect(find.text(RushCopy.chooseTitle), findsOneWidget);
    for (final d in RushDifficulty.values) {
      expect(find.byKey(RushChoosePanel.difficultyKey(d)), findsOneWidget);
    }
    await _tap(
      tester,
      find.byKey(RushChoosePanel.difficultyKey(RushDifficulty.medium)),
    );
    final s = _state(tester);
    expect(find.text('Your turn · Medium'), findsOneWidget);
    expect(
      find.text(
        'You rolled ${s.rollTotal}. Right: move ${s.rollTotal}. Wrong: move 1.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(RushQuestionView.timerKey), findsOneWidget);
    expect(find.text('20 s'), findsOneWidget);
    await _tap(
      tester,
      find.byKey(RushQuestionView.optionKey(s.ask!.round.correctIndex)),
    );
    expect(find.text(RushCopy.right), findsOneWidget);
    expect(find.text(RushCopy.othersHeading), findsOneWidget);
    expect(find.byKey(RushQuestionView.timerKey), findsNothing);
    await _tap(tester, find.byKey(RushQuestionView.continueKey));
    expect(_state(tester).phase, isNot(RushPhase.revealed));
  });

  testWidgets('a wrong answer shows the right one', (tester) async {
    await _reach(tester, _yourTurn);
    await _tap(
      tester,
      find.byKey(RushChoosePanel.difficultyKey(RushDifficulty.medium)),
    );
    final round = _state(tester).ask!.round;
    final wrong = round.correctIndex == 0 ? 1 : 0;
    await _tap(tester, find.byKey(RushQuestionView.optionKey(wrong)));
    expect(find.text(RushCopy.wrong), findsOneWidget);
    expect(
      find.textContaining(YourAnswer.of(round.options[wrong])),
      findsOneWidget,
    );
    expect(
      find.textContaining(RushCopy.answerIs(round.correctText)),
      findsOneWidget,
    );
  });

  testWidgets('a wrong typed answer shows what was typed', (tester) async {
    await _reach(tester, _yourTurn);
    await _tap(
      tester,
      find.byKey(RushChoosePanel.difficultyKey(RushDifficulty.hard)),
    );
    final round = _state(tester).ask!.round;
    await tester.enterText(find.byType(EditableText), ' not it ');
    await tester.pump();
    await _tap(tester, find.byKey(RushQuestionView.submitKey));
    expect(find.text(RushCopy.wrong), findsOneWidget);
    expect(find.textContaining(YourAnswer.of('not it')), findsOneWidget);
    expect(
      find.textContaining(RushCopy.answerIs(round.correctText)),
      findsOneWidget,
    );
  });

  testWidgets('a hard question is typed', (tester) async {
    await _reach(tester, _yourTurn);
    await _tap(
      tester,
      find.byKey(RushChoosePanel.difficultyKey(RushDifficulty.hard)),
    );
    expect(find.byKey(RushQuestionView.submitKey), findsOneWidget);
    await tester.enterText(
      find.byType(EditableText),
      _state(tester).ask!.round.answer,
    );
    await tester.pump();
    await _tap(tester, find.byKey(RushQuestionView.submitKey));
    expect(find.text(RushCopy.right), findsOneWidget);
  });

  testWidgets("a classmate's turn: answer along", (tester) async {
    await _reach(
      tester,
      (s) => s.phase == RushPhase.answering && s.ask!.kind == RushAskKind.along,
    );
    final name = RushCopy.who(
      _state(tester).match,
      _state(tester).match.active.id,
    );
    expect(find.text("$name's turn · Answer along"), findsOneWidget);
  });

  testWidgets('the turn ends with what it did and "Next turn"', (tester) async {
    await _reach(
      tester,
      (s) => s.phase == RushPhase.summary && s.turnNotes.isNotEmpty,
    );
    final s = _state(tester);
    expect(
      find.text(RushCopy.turnOf(s.match, s.match.active.id)),
      findsOneWidget,
    );
    expect(
      find.text(RushCopy.noteText(s.match, s.turnNotes.first)),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(RushSummaryPanel.continueKey));
    expect(_state(tester).turnStart, greaterThanOrEqualTo(s.turnStart));
  });

  testWidgets('the Canteen: buy what you can pay for, then leave', (
    tester,
  ) async {
    await _reach(tester, (s) => s.phase == RushPhase.shopping);
    expect(find.text(RushCopy.canteenTitle), findsOneWidget);
    final s = _state(tester);
    final credit = tester.widget<Widget>(find.byKey(RushShopPanel.creditKey));
    expect(credit, isNotNull);
    final affordable = RushItem.values.where(
      (i) => s.match.canBuy(RushState.you, i),
    );
    if (affordable.isNotEmpty) {
      final item = affordable.first;
      await _tap(tester, find.byKey(RushShopPanel.buyKey(item)));
      expect(_state(tester).me.items, contains(item));
    }
    await _tap(tester, find.byKey(RushShopPanel.leaveKey));
    expect(_state(tester).phase, isNot(RushPhase.shopping));
  });

  testWidgets('a Duel: pick a rival on screen', (tester) async {
    await _reach(
      tester,
      (s) => s.phase == RushPhase.picking && s.pick == RushPick.duel,
    );
    expect(find.text(RushCopy.pickTitle(RushPick.duel)), findsOneWidget);
    final rival = _state(tester).match.rivalsOf(RushState.you).first;
    await _tap(tester, find.byKey(RushPickPanel.playerKey(rival.id)));
    expect(find.text('Duel with ${rival.name} · 1 of 3'), findsOneWidget);
  });

  testWidgets('the results: winner, standings, reward, again and done', (
    tester,
  ) async {
    await _open(tester);
    expect(await _playUntil(tester, (_) => false), isFalse);
    await tester.pumpAndSettle();
    final s = _state(tester);
    expect(find.byType(RushResultsView), findsOneWidget);
    expect(find.text(RushCopy.winnerLine(s.match)), findsOneWidget);
    expect(find.text(RushCopy.standingsHeading), findsOneWidget);
    await tester.ensureVisible(find.byKey(RushResultsView.rewardKey));
    expect(find.text(RushCopy.rewardOf(s)), findsOneWidget);
    await _tap(tester, find.byKey(RushResultsView.playAgainKey));
    await tester.pump();
    expect(_state(tester).match.round, 1);
    expect(find.byType(RushResultsView), findsNothing);
  });

  testWidgets('Done leaves for the Play tab', (tester) async {
    await _open(tester);
    await _playUntil(tester, (_) => false);
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(RushResultsView.doneKey));
    expect(find.byType(SemesterRushScreen), findsNothing);
  });

  testWidgets('leaving a match against the computer asks first', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.byTooltip(SemesterRushScreen.closeLabel));
    await tester.pumpAndSettle();
    expect(find.text(RushCopy.leaveTitle), findsOneWidget);
    expect(find.text(RushCopy.leaveSoloBody), findsOneWidget);

    await _tap(tester, find.byKey(LeaveGameSheet.stayKey));
    expect(find.byType(LeaveGameSheet), findsNothing);
    expect(find.byType(SemesterRushScreen), findsOneWidget);

    // Back asks too; Leave ends the match.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LeaveGameSheet), findsOneWidget);
    await _tap(tester, find.byKey(LeaveGameSheet.leaveKey));
    expect(find.byType(SemesterRushScreen), findsNothing);
  });

  testWidgets('a finished match leaves without asking', (tester) async {
    await _open(tester);
    await _playUntil(tester, (_) => false);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LeaveGameSheet), findsNothing);
    expect(find.byType(SemesterRushScreen), findsNothing);
  });

  testWidgets('a quiz with too few questions says so', (tester) async {
    const small = RushSetup(quizId: 'ite13-quiz-4');
    await _open(tester, setup: small);
    await tester.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text(RushCopy.unplayableTitle), findsOneWidget);
  });

  testWidgets('a quiz that fails to load offers a retry', (tester) async {
    await _open(tester, config: errorConfig);
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
  });

  group('fits', () {
    for (final (size, scale) in [
      (const Size(360, 740), 1.0),
      (const Size(428, 926), 1.0),
      (const Size(360, 740), 1.3),
    ]) {
      testWidgets('${size.width.toInt()} at ×$scale', (tester) async {
        setTextScale(tester, scale);
        await _reach(tester, _yourTurn, size: size);
        expect(tester.takeException(), isNull);
        await _tap(
          tester,
          find.byKey(RushChoosePanel.difficultyKey(RushDifficulty.medium)),
        );
        expect(tester.takeException(), isNull);
        await _playUntil(tester, (s) => s.phase == RushPhase.shopping);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _playUntil(tester, (_) => false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('setup', () {
    testWidgets('Semester Rush has its own match settings', (tester) async {
      useSize(tester, const Size(428, 926));
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpHome(
        tester,
        location: Routes.quizSetup(_quiz, mode: GameMode.semesterRush.name),
        overrides: [semesterRushClockProvider.overrideWithValue(false)],
      );
      await tester.pumpAndSettle();
      expect(find.text(QuizSetupScreen.rushHeading), findsOneWidget);
      expect(find.text('Game settings'), findsNothing);
      // Friends online first (D-36): the length only, then "Create room".
      expect(find.text(QuizSetupScreen.rushNote), findsOneWidget);
      expect(find.text(QuizSetupScreen.createRoomLabel), findsOneWidget);
      expect(find.byKey(QuizSetupScreen.rushClassmatesKey(5)), findsNothing);
      await _tap(
        tester,
        find.byKey(QuizSetupScreen.rushOnlineKey(online: false)),
      );
      expect(find.text(QuizSetupScreen.rushPracticeNote), findsOneWidget);
      expect(find.text(QuizSetupScreen.startLabel), findsOneWidget);
      await _tap(
        tester,
        find.byKey(QuizSetupScreen.rushLengthKey(RushLength.full)),
      );
      await _tap(tester, find.byKey(QuizSetupScreen.rushClassmatesKey(5)));
      await _tap(
        tester,
        find.byKey(QuizSetupScreen.rushLevelKey(RushLevel.senior)),
      );
      await _tap(tester, find.text(QuizSetupScreen.startLabel));
      final screen = tester.widget<SemesterRushScreen>(
        find.byType(SemesterRushScreen),
      );
      expect(
        screen.setup,
        RushSetup(
          quizId: _quiz,
          length: RushLength.full,
          classmates: List.filled(5, RushLevel.senior),
        ),
      );
    });
  });
}
