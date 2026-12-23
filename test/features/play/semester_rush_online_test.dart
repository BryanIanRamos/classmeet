import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/semester_rush_controller.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Semester Rush online (D-36): a room's seats make the match, people play
/// through the fake's requests, the user's steps have clocks, and whoever
/// lets their turns run out is away while a computer plays for them.

const _you = RushState.you;

/// Waits that end at once, or when the test releases them.
class _Waits {
  /// Off at first: people join and answer at once until a test holds them.
  bool hold = false;
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    if (!hold) return Future.value();
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  Future<void> release() async {
    while (pending.isNotEmpty) {
      final now = [...pending];
      pending.clear();
      for (final done in now) {
        done.complete();
      }
      await pumpEventQueue();
    }
  }
}

final class _Table {
  _Table(this.container, this.setup, this.rooms, this.waits);

  final ProviderContainer container;
  final RushSetup setup;
  final FakeRushRoomRepository rooms;
  final _Waits waits;

  String get code => setup.roomCode!;
  RushState get s =>
      container.read(semesterRushControllerProvider(setup)).requireValue;
  SemesterRushController get ctl =>
      container.read(semesterRushControllerProvider(setup).notifier);

  Future<RushRoom> room() => rooms.watchRoom(code).first;

  /// Ticks [seconds] times, letting the match move after each.
  Future<void> tick([int seconds = 1]) async {
    for (var i = 0; i < seconds; i++) {
      ctl.tick();
      await pumpEventQueue();
    }
  }

  /// Answers the question on screen right or wrong.
  void answer({bool right = true}) {
    final round = s.ask!.round;
    if (round.isTyped) {
      ctl.type(right ? round.answer : '${round.answer} nope');
      ctl.submit();
    } else {
      ctl.answer(
        right
            ? round.correctIndex
            : [
                for (var i = 0; i < round.options.length; i++)
                  if (i != round.correctIndex && !round.removed.contains(i)) i,
              ].first,
      );
    }
  }

  /// Does what the phase asks, as a user who never lets a clock run out.
  Future<void> step() async {
    switch (s.phase) {
      case RushPhase.choosing:
        ctl.choose(RushDifficulty.medium);
      case RushPhase.answering:
        answer();
      case RushPhase.revealed when !s.allIn:
        await waits.release();
      case RushPhase.revealed || RushPhase.event || RushPhase.summary:
        ctl.next();
      case RushPhase.picking:
        ctl.pickPlayer(s.match.rivalsOf(_you).first.id);
      case RushPhase.shopping:
        ctl.leaveCanteen();
      case RushPhase.waiting:
        await waits.release();
        ctl.tick();
      case RushPhase.starting ||
          RushPhase.moving ||
          RushPhase.finished ||
          RushPhase.unplayable:
        return;
    }
    await pumpEventQueue();
  }

  /// Plays until [stop] holds or the match is over; true when [stop] held.
  Future<bool> playUntil(bool Function(RushState s) stop) async {
    for (var i = 0; i < 4000; i++) {
      if (stop(s)) return true;
      if (s.phase == RushPhase.finished) return false;
      await step();
    }
    fail('The match did not end');
  }
}

/// A started room with the student as host, [people] (who join at once)
/// and [computers], and its match.
Future<_Table> _table({
  int seed = 7,
  List<String> people = const ['ara-dela-cruz', 'joshua-reyes'],
  List<RushLevel> computers = const [RushLevel.senior],
  RushLength length = RushLength.quick,
}) async {
  final waits = _Waits();
  final rooms = FakeRushRoomRepository(
    FakeConfig.instant,
    wait: waits.call,
    random: Random(seed),
  );
  final room = await rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: length,
  );
  for (final id in people) {
    await rooms.invite(room.code, id);
  }
  for (final level in computers) {
    await rooms.addComputer(room.code, level);
  }
  await pumpEventQueue();
  await rooms.start(room.code);
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      semesterRushRandomProvider.overrideWithValue(Random(seed)),
      semesterRushClockProvider.overrideWithValue(false),
      rushRoomRepositoryProvider.overrideWithValue(rooms),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  final setup = RushSetup(quizId: sampleQuizId, roomCode: room.code);
  final provider = semesterRushControllerProvider(setup);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  await pumpEventQueue();
  return _Table(container, setup, rooms, waits);
}

/// A table whose match reaches [stop], trying seeds in turn.
Future<_Table> _reach(
  bool Function(RushState s) stop, {
  List<String> people = const ['ara-dela-cruz', 'joshua-reyes'],
  List<RushLevel> computers = const [RushLevel.senior],
  RushLength length = RushLength.quick,
}) async {
  for (var seed = 1; seed <= 30; seed++) {
    final t = await _table(
      seed: seed,
      people: people,
      computers: computers,
      length: length,
    );
    if (await t.playUntil(stop)) return t;
  }
  fail('No seed reached the state');
}

void main() {
  group('setup', () {
    test('a room code in the link', () {
      final setup = RushSetup.fromQuery(sampleQuizId, const {'room': 'QZ7M4'});
      expect(setup.roomCode, 'QZ7M4');
      expect(setup.isOnline, isTrue);
      expect(setup.toQuery(), {'room': 'QZ7M4'});
      expect(RushSetup.fromQuery(sampleQuizId, setup.toQuery()), setup);
      expect(RushSetup.fromQuery(sampleQuizId, const {}).isOnline, isFalse);
    });

    test("the room's seats and length make the match", () async {
      final t = await _table(length: RushLength.full);
      final s = t.s;
      expect(s.online, isTrue);
      expect(s.people, {'ara-dela-cruz', 'joshua-reyes'});
      expect(s.match.length, RushLength.full);
      expect(
        {for (final p in s.match.players) p.id: (p.name, p.level)},
        {
          _you: ('You', null),
          'ara-dela-cruz': ('Ara', null),
          'joshua-reyes': ('Joshua', null),
          'computer-1': ('Rafa', RushLevel.senior),
        },
      );
    });

    test('a room of computers only has no clocks', () async {
      final t = await _table(people: const []);
      expect(t.s.online, isFalse);
      await t.playUntil((s) => s.phase == RushPhase.choosing);
      expect(t.s.stepSecondsLeft, isNull);
    });

    test('a room the student is not in fails to open', () async {
      final waits = _Waits();
      final rooms = FakeRushRoomRepository(
        FakeConfig.instant,
        wait: waits.call,
      );
      final container = ProviderContainer(
        overrides: [
          fakeConfigProvider.overrideWithValue(FakeConfig.instant),
          rushRoomRepositoryProvider.overrideWithValue(rooms),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);
      const setup = RushSetup(quizId: sampleQuizId, roomCode: 'QZ7M4');
      final provider = semesterRushControllerProvider(setup);
      container.listen(provider, (_, _) {});
      await expectLater(container.read(provider.future), throwsA(anything));
    });
  });

  group('clocks', () {
    test('choosing runs out: Medium; twice in a row: away', () async {
      final t = await _reach(
        (s) => s.phase == RushPhase.choosing,
        length: RushLength.full,
      );
      expect(t.s.stepSecondsLeft, RushRules.chooseSeconds);
      await t.tick(RushRules.chooseSeconds - 1);
      expect(t.s.phase, RushPhase.choosing);
      expect(t.s.stepSecondsLeft, 1);
      await t.tick();
      expect(t.s.phase, RushPhase.answering);
      expect(t.s.ask!.kind, RushAskKind.turn);
      expect(t.s.difficulty, RushDifficulty.medium);
      expect(t.s.youAreAway, isFalse);

      await t.playUntil((s) => s.phase == RushPhase.choosing);
      await t.tick(RushRules.chooseSeconds);
      expect(t.s.youAreAway, isTrue);
      expect((await t.room()).me!.state, RushSeatState.away);
      // A computer played the turn: no question for the user.
      expect(t.s.ask?.kind, isNot(RushAskKind.turn));

      // Away, the user is asked nothing until they are back.
      final asked = <RushPhase>{};
      final round = t.s.match.round;
      for (var i = 0; i < 200 && t.s.match.round < round + 2; i++) {
        asked.add(t.s.phase);
        await t.step();
      }
      expect(t.s.phase, isNot(RushPhase.finished));
      expect(
        asked.intersection({
          RushPhase.choosing,
          RushPhase.answering,
          RushPhase.picking,
          RushPhase.shopping,
          RushPhase.event,
        }),
        isEmpty,
      );

      t.ctl.imBack();
      await pumpEventQueue();
      expect(t.s.youAreAway, isFalse);
      expect((await t.room()).me!.state, RushSeatState.playing);
      expect(
        await t.playUntil(
          (s) =>
              s.phase == RushPhase.answering || s.phase == RushPhase.choosing,
        ),
        isTrue,
      );
    });

    test('choosing in time resets the count', () async {
      final t = await _reach((s) => s.phase == RushPhase.choosing);
      await t.tick(RushRules.chooseSeconds);
      await t.playUntil((s) => s.phase == RushPhase.choosing);
      t.ctl.choose(RushDifficulty.easy);
      await pumpEventQueue();
      await t.playUntil((s) => s.phase == RushPhase.choosing);
      await t.tick(RushRules.chooseSeconds);
      expect(t.s.youAreAway, isFalse);
    });

    test('an answer and a summary move on by themselves', () async {
      final t = await _reach(
        (s) =>
            s.phase == RushPhase.revealed &&
            s.allIn &&
            s.stepSecondsLeft != null,
      );
      expect(t.s.stepSecondsLeft, RushRules.pauseSeconds);
      final at = t.s.match.log.length;
      await t.tick(RushRules.pauseSeconds);
      expect(t.s.phase, isNot(RushPhase.revealed));
      expect(t.s.match.log.length, greaterThanOrEqualTo(at));

      await t.playUntil((s) => s.phase == RushPhase.summary);
      final turn = (t.s.match.round, t.s.match.turn);
      expect(t.s.stepSecondsLeft, RushRules.pauseSeconds);
      await t.tick(RushRules.pauseSeconds);
      expect((t.s.match.round, t.s.match.turn), isNot(turn));
    });

    test("a pick runs out: the computer's pick", () async {
      final t = await _reach((s) => s.phase == RushPhase.picking);
      expect(t.s.stepSecondsLeft, RushRules.pickSeconds);
      final pick = t.s.pick;
      await t.tick(RushRules.pickSeconds);
      expect(t.s.phase, isNot(RushPhase.picking));
      expect(t.s.pick, isNull);
      expect(pick, isNotNull);
    });

    test('the Canteen runs out: the user leaves without buying', () async {
      final t = await _reach((s) => s.phase == RushPhase.shopping);
      expect(t.s.stepSecondsLeft, RushRules.canteenSeconds);
      final items = t.s.me.items;
      final merits = t.s.me.merits;
      await t.tick(RushRules.canteenSeconds);
      expect(t.s.phase, isNot(RushPhase.shopping));
      expect(t.s.me.items, items);
      expect(t.s.me.merits, merits);
    });
  });

  group('people at the table', () {
    test("on a person's turn the match waits for their choice", () async {
      final t = await _table();
      t.waits.hold = true;
      final reached = await t.playUntil(
        (s) =>
            s.phase == RushPhase.waiting &&
            s.waiting?.kind == RushWaitKind.choosing,
      );
      expect(reached, isTrue);
      final waiting = t.s.waiting!;
      expect(waiting.ids, [t.s.match.active.id]);
      expect(t.s.people, contains(t.s.match.active.id));
      expect(waiting.secondsLeft, RushRules.chooseSeconds);
      await t.tick();
      expect(t.s.waiting!.secondsLeft, RushRules.chooseSeconds - 1);
      await t.waits.release();
      expect(t.s.waiting?.kind, isNot(RushWaitKind.choosing));
    });

    test('answers fill in as people send them; Continue waits', () async {
      final t = await _table();
      t.waits.hold = true;
      expect(
        await t.playUntil(
          (s) =>
              s.phase == RushPhase.answering &&
              s.others.values.any((r) => r == null),
        ),
        isTrue,
      );
      t.answer();
      await pumpEventQueue();
      expect(t.s.phase, RushPhase.revealed);
      expect(t.s.allIn, isFalse);
      expect(t.s.stepSecondsLeft, isNull);
      final left = t.s.secondsLeft!;
      await t.tick();
      expect(t.s.secondsLeft, left - 1, reason: 'the question clock runs on');
      t.ctl.next();
      await pumpEventQueue();
      expect(t.s.phase, RushPhase.revealed, reason: 'not everyone answered');
      await t.waits.release();
      expect(t.s.allIn, isTrue);
      expect(t.s.others.values, everyElement(isNotNull));
      expect(t.s.stepSecondsLeft, RushRules.pauseSeconds);
      t.ctl.next();
      await pumpEventQueue();
      expect(t.s.phase, isNot(RushPhase.revealed));
    });

    test('Jomar lets his turns run out: away, then back', () async {
      final t = await _table(
        seed: 3,
        people: const ['jomar-villanueva', 'ara-dela-cruz'],
        computers: const [],
        length: RushLength.full,
      );
      // With waits that end at once he comes back within a step, so every
      // state the match goes through is watched.
      var away = false;
      var back = false;
      t.container.listen(semesterRushControllerProvider(t.setup), (_, next) {
        final s = next.value;
        if (s == null) return;
        if (s.away.contains('jomar-villanueva')) {
          away = true;
        } else if (away) {
          back = true;
        }
      });
      await t.playUntil((_) => false);
      expect(away, isTrue);
      expect(back, isTrue);
      expect(t.s.phase, RushPhase.finished);
    });

    test('Eya leaves in round 5; a computer plays her seat', () async {
      final t = await _table(
        people: const ['eya-santos', 'ara-dela-cruz'],
        computers: const [],
      );
      expect(await t.playUntil((s) => s.left.isNotEmpty), isTrue);
      expect(t.s.left, {'eya-santos'});
      expect(t.s.match.round, greaterThanOrEqualTo(5));
      await t.playUntil((_) => false);
      expect(t.s.phase, RushPhase.finished);
      expect(t.s.match.players.map((p) => p.id), contains('eya-santos'));
    });

    test('a whole match ends, pays once and finishes the room', () async {
      final t = await _table(seed: 11);
      await t.playUntil((_) => false);
      expect(t.s.phase, RushPhase.finished);
      await pumpEventQueue();
      expect((await t.room()).status, RushRoomStatus.finished);
      expect(t.s.xp, greaterThan(0));
    });

    test('leaving in the middle leaves the room', () async {
      final t = await _table();
      await t.ctl.leave();
      expect((await t.room()).me!.state, RushSeatState.left);
    });
  });

  test('practice has no clocks and never waits for people', () async {
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        semesterRushRandomProvider.overrideWithValue(Random(7)),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    const setup = RushSetup(quizId: sampleQuizId);
    final provider = semesterRushControllerProvider(setup);
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    await pumpEventQueue();
    final s = container.read(provider).requireValue;
    expect(s.online, isFalse);
    expect(s.people, isEmpty);
    expect(s.stepSecondsLeft, isNull);
  });
}
