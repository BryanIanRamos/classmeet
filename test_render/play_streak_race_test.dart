import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/streak_race_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/presentation/screens/rush_room_screen.dart';
import 'package:classmeet/features/play/presentation/screens/streak_race_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Waits held until the render releases them.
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

final _waits = _Waits();
const _seed = 3;

FakeRushRoomRepository _repo() => FakeRushRoomRepository(
  FakeConfig.instant,
  wait: _waits.call,
  random: Random(_seed),
);

Future<RushRoom> _open(FakeRushRoomRepository rooms) => rooms.createRoom(
  quizId: sampleQuizId,
  quizTitle: 'Intro to Computing Quiz',
  length: RushLength.quick,
  game: RoomGame.streakRace,
);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(StreakRaceScreen)));

/// A Streak Run race (D-37, INC-109, no Figma frame), to look at by eye.
void main() {
  late String code;

  setUpAll(() async {
    code = (await _open(_repo())).code;
  });

  StreakRaceState state(WidgetTester t) =>
      _container(t).read(streakRaceControllerProvider(code)).requireValue;
  StreakRaceController ctl(WidgetTester t) =>
      _container(t).read(streakRaceControllerProvider(code).notifier);

  /// Fills the room with Ara and Joshua, starts it, and opens the race.
  Future<void> seat(WidgetTester t) async {
    _waits
      ..hold = false
      ..pending.clear();
    final rooms = _container(t).read(rushRoomRepositoryProvider);
    final room = await _open(rooms as FakeRushRoomRepository);
    expect(room.code, code);
    await rooms.invite(code, 'ara-dela-cruz');
    await rooms.invite(code, 'joshua-reyes');
    await t.pump();
    await rooms.start(code);
    _waits.hold = true;
    _container(t).invalidate(streakRaceControllerProvider(code));
    await t.pump();
    await t.pump();
  }

  /// [rightFirst] questions right, everyone answering; then on the next
  /// question the user answers ([right]) while the others still think.
  Future<void> play(
    WidgetTester t, {
    required int rightFirst,
    bool? right,
    bool release = false,
  }) async {
    for (var i = 0; i < rightFirst; i++) {
      ctl(t).answer(state(t).question.correctIndex);
      await _waits.release(t);
      await ctl(t).next();
      await t.pump();
    }
    if (right != null) {
      final q = state(t).question;
      ctl(t).answer(right ? q.correctIndex : (q.correctIndex == 0 ? 1 : 0));
      await t.pump();
    }
    if (release) await _waits.release(t);
  }

  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    streakRunClockProvider.overrideWithValue(false),
    rushRoomRepositoryProvider.overrideWith((_) => _repo()),
  ];

  Future<void> render(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester t) prepare, {
    bool fullPage = false,
  }) => renderScreen(
    tester,
    'streak-race/$name',
    StreakRaceScreen(code: code),
    overrides: overrides,
    fullPage: fullPage,
    prepare: (t) async {
      await t.pump();
      await seat(t);
      await prepare(t);
    },
  );

  testWidgets('streak race: answered, waiting for the others', (tester) async {
    await render(tester, '01_waiting', (t) async {
      await play(t, rightFirst: 3, right: true);
      for (var i = 0; i < 6; i++) {
        ctl(t).tick();
      }
      await t.pump();
    });
  });

  testWidgets('streak race: the question closed', (tester) async {
    await render(
      tester,
      '02_revealed',
      (t) => play(t, rightFirst: 3, right: true, release: true),
    );
  });

  testWidgets('streak race: out of lives, watching', (tester) async {
    await render(tester, '03_watching', (t) async {
      for (var i = 0; i < StreakRunRules.lives; i++) {
        await play(t, rightFirst: 0, right: false, release: true);
        await ctl(t).next();
        await t.pump();
      }
    });
  });

  testWidgets('streak race: the results', (tester) async {
    await render(tester, '04_results', (t) async {
      await play(t, rightFirst: 4);
      for (var i = 0; i < 40 && !state(t).finished; i++) {
        if (state(t).myMark == RaceMark.pending) {
          final q = state(t).question;
          ctl(t).answer(q.correctIndex == 0 ? 1 : 0);
        }
        await _waits.release(t);
        await ctl(t).next();
        await t.pump();
      }
    }, fullPage: true);
  });

  testWidgets('streak race room: the host', (tester) async {
    final rooms = _repo();
    _waits.hold = false;
    final room = await _open(rooms);
    await rooms.invite(room.code, 'ara-dela-cruz');
    await tester.pump();
    await renderScreen(
      tester,
      'streak-race/05_room',
      RushRoomScreen(code: room.code),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
      ],
    );
  });
}
