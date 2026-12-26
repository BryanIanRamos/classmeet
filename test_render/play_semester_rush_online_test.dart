import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/rush_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/semester_rush_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_rush_rooms.dart';
import 'package:classmeet/features/play/presentation/widgets/rush_join_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Waits that end at once, or, held, when the render releases them.
class _Waits {
  bool hold = false;
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    if (!hold) return Future.value();
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  void reset() {
    hold = false;
    pending.clear();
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

final _waits = _Waits();

/// The match in Joshua's sample room, with Ara: the student joins it and
/// gets ready, and Joshua starts.
const _online = RushSetup(quizId: sampleQuizId, roomCode: sampleRushRoomCode);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SemesterRushScreen)));

SemesterRushController _ctl(WidgetTester tester) =>
    _container(tester).read(semesterRushControllerProvider(_online).notifier);

RushState _state(WidgetTester tester) => _container(
  tester,
).read(semesterRushControllerProvider(_online)).requireValue;

/// Seats the student in Joshua's room, lets him start, and opens the match
/// (the first build found the student not in the room yet).
Future<void> _seat(WidgetTester tester) async {
  _waits.reset();
  final rooms = _container(tester).read(rushRoomRepositoryProvider);
  await rooms.joinRoom(sampleRushRoomCode);
  await rooms.setReady(sampleRushRoomCode, ready: true);
  await tester.pump();
  _waits.hold = true;
  _container(tester).invalidate(semesterRushControllerProvider(_online));
  await tester.pump();
  await tester.pump();
}

/// Plays right answers at Medium (or lets the user's turns run out),
/// releasing the people whenever the match waits for them, until [stop].
Future<void> _until(
  WidgetTester tester,
  bool Function(RushState s) stop, {
  bool letTurnsRunOut = false,
}) async {
  for (var i = 0; i < 5000; i++) {
    final s = _state(tester);
    if (stop(s)) return;
    final c = _ctl(tester);
    switch (s.phase) {
      case RushPhase.choosing when letTurnsRunOut:
        for (var t = 0; t < RushRules.chooseSeconds; t++) {
          c.tick();
          await tester.pump();
        }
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
      case RushPhase.starting || RushPhase.moving:
        break;
      case RushPhase.finished || RushPhase.unplayable:
        fail('The match ended first');
    }
    await tester.pump();
  }
  fail('The state never came');
}

/// Semester Rush online (D-36, no Figma frame): the room, joining, and the
/// match's clocks and waits, to look at by eye.
void main() {
  final matchOverrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    semesterRushRandomProvider.overrideWith((_) => Random(3)),
    semesterRushClockProvider.overrideWithValue(false),
    rushRoomRepositoryProvider.overrideWith(
      (_) => FakeRushRoomRepository(
        FakeConfig.instant,
        wait: _waits.call,
        random: Random(3),
      ),
    ),
  ];

  Future<void> renderMatch(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester tester) prepare, {
    bool fullPage = false,
  }) => renderScreen(
    tester,
    'semester-rush/$name',
    const SemesterRushScreen(setup: _online),
    overrides: matchOverrides,
    fullPage: fullPage,
    prepare: (tester) async {
      await tester.pump();
      await _seat(tester);
      await prepare(tester);
    },
  );

  testWidgets('semester rush online: your turn has a clock', (tester) async {
    await renderMatch(
      tester,
      '13_online_your_turn',
      (t) => _until(t, (s) => s.phase == RushPhase.choosing),
      fullPage: true,
    );
  });

  testWidgets('semester rush online: waiting for a person', (tester) async {
    await renderMatch(
      tester,
      '14_online_waiting',
      (t) => _until(
        t,
        (s) =>
            s.phase == RushPhase.waiting &&
            s.waiting?.kind == RushWaitKind.choosing,
      ),
      fullPage: true,
    );
  });

  testWidgets('semester rush online: answers coming in', (tester) async {
    await renderMatch(
      tester,
      '15_online_answers',
      (t) => _until(t, (s) => s.phase == RushPhase.revealed && !s.allIn),
      fullPage: true,
    );
  });

  testWidgets("semester rush online: you're away", (tester) async {
    await renderMatch(tester, '16_online_away', (t) async {
      await _until(t, (s) => s.youAreAway, letTurnsRunOut: true);
      await _until(t, (s) => s.phase == RushPhase.summary);
    }, fullPage: true);
  });

  testWidgets('semester rush online: leave the match?', (tester) async {
    await renderMatch(tester, '17_online_leave', (t) async {
      await _until(t, (s) => s.phase == RushPhase.choosing);
      await t.tap(find.byTooltip(SemesterRushScreen.closeLabel));
      await t.pumpAndSettle();
    });
  });

  testWidgets('semester rush room: the host', (tester) async {
    final rooms = FakeRushRoomRepository(
      FakeConfig.instant,
      wait: (_) => Future.value(),
      random: Random(5),
    );
    final room = await rooms.createRoom(
      quizId: sampleQuizId,
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.quick,
    );
    for (final id in const ['ara-dela-cruz', 'mika-ramos', 'bea-lim']) {
      await rooms.invite(room.code, id);
    }
    await rooms.addComputer(room.code, RushLevel.senior);
    await tester.pump();
    await renderScreen(
      tester,
      'semester-rush/18_room_host',
      RushRoomScreen(code: room.code),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
      ],
      fullPage: true,
    );
  });

  testWidgets('semester rush room: a guest', (tester) async {
    final rooms = FakeRushRoomRepository(
      FakeConfig.instant,
      wait: (_) => Completer<void>().future,
    );
    await rooms.joinRoom(sampleRushRoomCode);
    await renderScreen(
      tester,
      'semester-rush/19_room_guest',
      const RushRoomScreen(code: sampleRushRoomCode),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
      ],
    );
  });

  testWidgets('semester rush rooms: join with a wrong code', (tester) async {
    await renderScreen(
      tester,
      'semester-rush/20_join_wrong_code',
      const PlayHubScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWith(
          (_) => FakeRushRoomRepository(
            FakeConfig.instant,
            wait: (_) => Completer<void>().future,
          ),
        ),
      ],
      prepare: (t) async {
        final open = find.text(PlayHubRushRooms.joinWithCodeLabel);
        await t.ensureVisible(open);
        await t.pumpAndSettle();
        await t.tap(open);
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'ZZZZZ');
        await t.pump();
        await t.tap(find.text(RushJoinSheet.joinLabel).last);
        await t.pumpAndSettle();
      },
    );
  });
}
