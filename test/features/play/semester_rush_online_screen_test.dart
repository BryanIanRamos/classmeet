import 'dart:async';
import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_board.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_copy.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_online.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_panels.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_question_view.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_results_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Semester Rush online on screen (D-36): the clocks on the user's steps,
/// the waiting panel, answers filling in, a summary that goes on by
/// itself, the standings' tags, "You're away" with "I'm back", and leaving
/// a match that is still on.

/// Waits that end at once, or when the test releases them.
class _Waits {
  bool hold = false;
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    if (!hold) return Future.value();
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  Future<void> release(WidgetTester tester) async {
    while (pending.isNotEmpty) {
      final now = [...pending];
      pending.clear();
      for (final done in now) {
        done.complete();
      }
      await tester.pump();
    }
  }
}

late _Waits _waits;
late FakeRushRoomRepository _rooms;
late RushSetup _setup;

/// A started room with the student as host, Ara and Joshua (people) and a
/// Senior computer; the match open on screen, people held until released.
Future<void> _open(
  WidgetTester tester, {
  int seed = 7,
  Size size = const Size(428, 926),
}) async {
  _waits = _Waits();
  _rooms = FakeRushRoomRepository(
    FakeConfig.instant,
    wait: _waits.call,
    random: Random(seed),
  );
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
  );
  for (final id in const ['ara-dela-cruz', 'joshua-reyes']) {
    await _rooms.invite(room.code, id);
  }
  await _rooms.addComputer(room.code, RushLevel.senior);
  await tester.pump();
  await _rooms.start(room.code);
  _waits.hold = true;
  _setup = RushSetup(quizId: sampleQuizId, roomCode: room.code);

  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: Routes.semesterRush(_setup.quizId, _setup.toQuery()),
    size: size,
    overrides: [
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
      semesterRushRandomProvider.overrideWithValue(Random(seed)),
      semesterRushClockProvider.overrideWithValue(false),
    ],
  );
  await tester.pump();
}

RushState _state(WidgetTester tester) =>
    container(tester).read(semesterRushControllerProvider(_setup)).requireValue;

SemesterRushController _ctl(WidgetTester tester) =>
    container(tester).read(semesterRushControllerProvider(_setup).notifier);

Future<void> _tick(WidgetTester tester, [int seconds = 1]) async {
  for (var i = 0; i < seconds; i++) {
    _ctl(tester).tick();
    await tester.pump();
  }
}

/// Plays as a user who answers right and never lets a clock run out
/// (unless [letChoosingRunOut]), releasing the people whenever the match
/// waits for them, until [stop] holds; false when the match ended first.
Future<bool> _playUntil(
  WidgetTester tester,
  bool Function(RushState s) stop, {
  bool letChoosingRunOut = false,
}) async {
  for (var i = 0; i < 3000; i++) {
    final s = _state(tester);
    if (stop(s)) return true;
    if (s.phase == RushPhase.finished) return false;
    final c = _ctl(tester);
    switch (s.phase) {
      case RushPhase.choosing when letChoosingRunOut:
        await _tick(tester, RushRules.chooseSeconds);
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
      case RushPhase.revealed when !s.allIn:
        await _waits.release(tester);
      case RushPhase.revealed || RushPhase.event || RushPhase.summary:
        c.next();
      case RushPhase.picking:
        c.pickPlayer(s.match.rivalsOf(RushState.you).first.id);
      case RushPhase.shopping:
        c.leaveCanteen();
      case RushPhase.waiting:
        await _waits.release(tester);
        c.tick();
      case RushPhase.starting ||
          RushPhase.moving ||
          RushPhase.finished ||
          RushPhase.unplayable:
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
  bool letChoosingRunOut = false,
}) async {
  for (var seed = 1; seed <= 30; seed++) {
    await _open(tester, seed: seed, size: size);
    if (await _playUntil(tester, stop, letChoosingRunOut: letChoosingRunOut)) {
      await tester.pump();
      return;
    }
  }
  fail('No seed reached the state');
}

Finder _clockReading(Key key, int seconds) => find.descendant(
  of: find.byKey(key),
  matching: find.text(RushCopy.secondsLeft(seconds)),
);

AppButton _button(WidgetTester tester, Key key) =>
    tester.widget<AppButton>(find.byKey(key));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

bool _waitingFor(RushState s, RushWaitKind kind) =>
    s.phase == RushPhase.waiting && s.waiting?.kind == kind;

void main() {
  testWidgets('your turn has a clock; at zero it plays Medium', (tester) async {
    await _reach(tester, (s) => s.phase == RushPhase.choosing);

    expect(
      _clockReading(RushPanel.clockKey, RushRules.chooseSeconds),
      findsOneWidget,
    );
    expect(
      find.text(RushCopy.whenTimeRunsOut(RushPhase.choosing)),
      findsOneWidget,
    );
    await _tick(tester, 3);
    expect(
      _clockReading(RushPanel.clockKey, RushRules.chooseSeconds - 3),
      findsOneWidget,
    );

    await _tick(tester, RushRules.chooseSeconds - 3);
    final s = _state(tester);
    expect(s.phase, isNot(RushPhase.choosing));
    expect(s.difficulty, RushDifficulty.medium);
  });

  testWidgets("a person's turn: who the match waits for, with seconds", (
    tester,
  ) async {
    await _reach(tester, (s) => _waitingFor(s, RushWaitKind.choosing));
    final s = _state(tester);
    final name = RushCopy.who(s.match, s.waiting!.ids.single);

    expect(find.byType(RushWaitPanel), findsOneWidget);
    expect(find.text('$name is choosing'), findsOneWidget);
    expect(find.text(RushCopy.waitBody(RushWaitKind.choosing)), findsOneWidget);
    expect(find.text(RushCopy.waitLimitNote), findsOneWidget);
    expect(
      _clockReading(RushPanel.clockKey, RushRules.chooseSeconds),
      findsOneWidget,
    );

    await _tick(tester);
    expect(
      _clockReading(RushPanel.clockKey, RushRules.chooseSeconds - 1),
      findsOneWidget,
    );

    await _waits.release(tester);
    expect(_waitingFor(_state(tester), RushWaitKind.choosing), isFalse);
  });

  testWidgets('answers fill in; Continue waits, then goes on by itself', (
    tester,
  ) async {
    await _reach(tester, (s) => s.phase == RushPhase.revealed && !s.allIn);
    final s = _state(tester);
    final out = [
      for (final MapEntry(:key, :value) in s.others.entries)
        if (value == null) key,
    ];

    expect(find.text(RushCopy.stillAnswering), findsNWidgets(out.length));
    expect(find.byKey(RushQuestionView.othersClockKey), findsOneWidget);
    expect(find.text(RushCopy.waitingFor(s.match, out)), findsOneWidget);
    expect(_button(tester, RushQuestionView.continueKey).onPressed, isNull);

    await _waits.release(tester);
    expect(_state(tester).allIn, isTrue);
    expect(find.text(RushCopy.stillAnswering), findsNothing);
    expect(find.byKey(RushQuestionView.othersClockKey), findsNothing);
    const pause = RushRules.pauseSeconds;
    expect(
      find.text(RushCopy.goesOnIn(RushCopy.continueLabel, pause)),
      findsOneWidget,
    );
    expect(_button(tester, RushQuestionView.continueKey).onPressed, isNotNull);

    await _tick(tester);
    expect(
      find.text(RushCopy.goesOnIn(RushCopy.continueLabel, pause - 1)),
      findsOneWidget,
    );
    await _tick(tester, pause - 1);
    expect(_state(tester).phase, isNot(RushPhase.revealed));
  });

  testWidgets('a summary reads "Next turn · 5 s" and goes on', (tester) async {
    await _reach(
      tester,
      (s) => s.phase == RushPhase.summary && s.stepSecondsLeft != null,
    );
    final turnStart = _state(tester).turnStart;
    const pause = RushRules.pauseSeconds;

    expect(
      find.text(RushCopy.goesOnIn(RushCopy.nextTurnLabel, pause)),
      findsOneWidget,
    );
    await _tick(tester, pause);
    final s = _state(tester);
    expect(s.phase != RushPhase.summary || s.turnStart != turnStart, isTrue);
  });

  testWidgets('the standings tag the computer, not the people', (tester) async {
    await _open(tester);
    await tester.pump();
    final s = _state(tester);
    final computers = [
      for (final p in s.match.players)
        if (p.id != RushState.you && !s.people.contains(p.id)) p.id,
    ];

    expect(computers, hasLength(1));
    expect(find.text(RushCopy.computerTag), findsOneWidget);
    expect(find.text(RushCopy.awayTag), findsNothing);
    expect(find.text(RushCopy.leftTag), findsNothing);
    expect(
      find.bySemanticsLabel(
        RegExp('${RushCopy.who(s.match, computers.single)}, Computer, '),
      ),
      findsOneWidget,
    );
  });

  testWidgets('every player has a token colour of their own', (tester) async {
    await _open(tester);
    final m = _state(tester).match;
    final colors = {for (final p in m.players) RushLook.tokenOf(m, p.id)};

    expect(colors, hasLength(m.players.length));
    expect(RushLook.tokenOf(m, RushState.you), RushLook.tokens.first);
  });

  testWidgets("two turns run out: You're away, then I'm back", (tester) async {
    await _reach(
      tester,
      (s) => s.youAreAway && s.phase != RushPhase.waiting,
      letChoosingRunOut: true,
    );
    await tester.pump();

    expect(find.byType(RushAwayPanel), findsOneWidget);
    expect(find.text(RushCopy.awayTitle), findsOneWidget);
    expect(find.text(RushCopy.awayTag), findsOneWidget);

    await _tap(tester, find.byKey(RushAwayPanel.backKey));
    expect(_state(tester).youAreAway, isFalse);
    expect(find.byType(RushAwayPanel), findsNothing);
    expect(find.text(RushCopy.awayTag), findsNothing);
  });

  testWidgets('Play again goes back to the room with everyone', (tester) async {
    await _open(tester);
    await _playUntil(tester, (s) => s.phase == RushPhase.finished);
    await tester.pumpAndSettle();
    final code = _setup.roomCode!;

    await _tap(tester, find.byKey(RushResultsView.playAgainKey));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.rushRoom(code));
    expect(find.byType(RushRoomScreen), findsOneWidget);
    final room = await _rooms.watchRoom(code).first;
    expect(room.status, RushRoomStatus.open);
    expect(room.players, hasLength(4));
    expect(room.canStart, isFalse, reason: 'the people get ready again');

    await _waits.release(tester);
    await tester.pumpAndSettle();
    expect((await _rooms.watchRoom(code).first).canStart, isTrue);
    await _tap(tester, find.byKey(RushRoomScreen.startKey));
    await tester.pumpAndSettle();
    expect(find.byType(SemesterRushScreen), findsOneWidget);
    expect(_state(tester).match.round, 1);
  });

  group('leaving', () {
    testWidgets('the close button asks; Stay keeps the match', (tester) async {
      await _open(tester);
      await _tap(tester, find.byTooltip(SemesterRushScreen.closeLabel));

      expect(find.byType(LeaveGameSheet), findsOneWidget);
      expect(find.text(RushCopy.leaveTitle), findsOneWidget);
      expect(find.text(RushCopy.leaveBody), findsOneWidget);

      await _tap(tester, find.byKey(LeaveGameSheet.stayKey));
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(find.byType(SemesterRushScreen), findsOneWidget);
      final room = await _rooms.watchRoom(_setup.roomCode!).first;
      expect(room.me?.state, RushSeatState.playing);
    });

    testWidgets('Leave gives the seat to a computer and closes', (
      tester,
    ) async {
      await _open(tester);
      // The phone's back button asks too.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LeaveGameSheet), findsOneWidget);

      await _tap(tester, find.byKey(LeaveGameSheet.leaveKey));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SemesterRushScreen), findsNothing);
      final room = await _rooms.watchRoom(_setup.roomCode!).first;
      expect(room.me?.state, RushSeatState.left);
    });

    testWidgets('practice asks too, with what leaving costs there', (
      tester,
    ) async {
      useSize(tester, const Size(428, 926));
      await pumpHome(
        tester,
        location: Routes.semesterRush(sampleQuizId),
        overrides: [
          semesterRushRandomProvider.overrideWithValue(Random(7)),
          semesterRushClockProvider.overrideWithValue(false),
        ],
      );
      await _tap(tester, find.byTooltip(SemesterRushScreen.closeLabel));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(RushCopy.leaveSoloBody), findsOneWidget);
      expect(find.text(RushCopy.leaveBody), findsNothing);
      await _tap(tester, find.byKey(LeaveGameSheet.leaveKey));
      expect(find.byType(SemesterRushScreen), findsNothing);
    });
  });

  for (final (size, scale) in const [
    (Size(360, 740), 1.0),
    (Size(428, 926), 1.0),
    (Size(360, 740), 1.3),
  ]) {
    testWidgets('fits ${size.width.toInt()} at ×$scale', (tester) async {
      setTextScale(tester, scale);
      await _reach(
        tester,
        (s) => _waitingFor(s, RushWaitKind.choosing),
        size: size,
      );
      expect(find.byType(RushWaitPanel), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _playUntil(
        tester,
        (s) => s.phase == RushPhase.revealed && !s.allIn,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await _playUntil(tester, (s) => s.youAreAway, letChoosingRunOut: true);
      await _playUntil(tester, (s) => s.phase == RushPhase.summary);
      await tester.pump();
      expect(find.byType(RushAwayPanel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
