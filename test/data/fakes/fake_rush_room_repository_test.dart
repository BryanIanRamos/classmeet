import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/rush_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

/// Semester Rush rooms on the fake server (D-36): the host's calls, the
/// sample people answering invites, the sample rooms and invites.

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

/// Waits that end when the test says so.
class _Waits {
  final pending = <(Duration, Completer<void>)>[];

  Future<void> call(Duration delay) {
    final done = Completer<void>();
    pending.add((delay, done));
    return done.future;
  }

  /// Ends every wait, and those they start, until none is left.
  Future<void> releaseAll() async {
    await pumpEventQueue();
    while (pending.isNotEmpty) {
      final now = [...pending];
      pending.clear();
      for (final (_, done) in now) {
        done.complete();
      }
      await pumpEventQueue();
    }
  }

  /// Ends the waits pending now, but not those they start.
  Future<void> releaseOnce() async {
    await pumpEventQueue();
    final now = [...pending];
    pending.clear();
    for (final (_, done) in now) {
      done.complete();
    }
    await pumpEventQueue();
  }
}

void main() {
  late _Waits waits;
  late FakeRushRoomRepository repo;

  setUp(() {
    waits = _Waits();
    repo = FakeRushRoomRepository(FakeConfig.instant, wait: waits.call);
  });

  Future<RushRoom> open() => repo.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
  );

  Map<String, RushSeatState> statesOf(RushRoom room) => {
    for (final seat in room.seats) seat.id: seat.state,
  };

  test('a new room: a code without look-alikes, the student hosts', () async {
    final room = await open();
    expect(room.code, hasLength(FakeRushRoomRepository.codeLength));
    expect(room.code, matches(RegExp(r'^[A-HJ-NP-Z2-9]+$')));
    expect(room.status, RushRoomStatus.open);
    expect(room.hostId, sampleUser.id);
    expect(room.iAmHost, isTrue);
    expect(room.me!.name, sampleUser.username);
    expect(room.me!.state, RushSeatState.ready);
    expect(room.canStart, isFalse, reason: 'one player is not a match');
    final other = await open();
    expect(other.code, isNot(room.code));
  });

  test(
    'invited friends answer: most join and get ready, Bea declines',
    () async {
      final room = await open();
      await repo.invite(room.code, 'ara-dela-cruz');
      final held = await repo.invite(room.code, 'bea-lim');
      expect(statesOf(held), {
        sampleUser.id: RushSeatState.ready,
        'ara-dela-cruz': RushSeatState.invited,
        'bea-lim': RushSeatState.invited,
      });
      expect(held.taken, hasLength(3));
      expect(held.players, hasLength(1));

      final seen = <RushRoom>[];
      final sub = repo.watchRoom(room.code).listen(seen.add);
      addTearDown(sub.cancel);
      await waits.releaseOnce();
      expect(statesOf(seen.last)['ara-dela-cruz'], RushSeatState.joined);
      expect(statesOf(seen.last)['bea-lim'], RushSeatState.declined);
      expect(seen.last.canStart, isFalse, reason: 'Ara is not ready yet');

      await waits.releaseAll();
      expect(statesOf(seen.last)['ara-dela-cruz'], RushSeatState.ready);
      expect(seen.last.taken, hasLength(2));
      expect(seen.last.canStart, isTrue);
      expect(seen.first.seats, hasLength(3), reason: 'the room as it was');
    },
  );

  test('a second invite of someone already in changes nothing', () async {
    final room = await open();
    await repo.invite(room.code, 'ara-dela-cruz');
    await waits.releaseAll();
    final again = await repo.invite(room.code, 'ara-dela-cruz');
    expect(statesOf(again)['ara-dela-cruz'], RushSeatState.ready);
    expect(waits.pending, isEmpty);
  });

  test('a declined friend can be invited again', () async {
    final room = await open();
    await repo.invite(room.code, 'bea-lim');
    await waits.releaseAll();
    final again = await repo.invite(room.code, 'bea-lim');
    expect(statesOf(again)['bea-lim'], RushSeatState.invited);
    expect(again.seats, hasLength(2));
  });

  test('computers take free seats with names nobody has', () async {
    final room = await open();
    await repo.invite(room.code, 'eya-santos');
    final one = await repo.addComputer(room.code, RushLevel.senior);
    final computer = one.seats.last;
    expect(computer.id, 'computer-1');
    expect(computer.name, sampleRushComputerNames.first);
    expect(computer.isComputer, isTrue);
    expect(computer.level, RushLevel.senior);
    expect(computer.state, RushSeatState.ready);
    final two = await repo.addComputer(room.code, RushLevel.freshman);
    expect(two.seats.last.name, sampleRushComputerNames[1]);
    expect(two.seats.last.id, 'computer-2');
  });

  test('a full room takes no more invites or computers', () async {
    final room = await open();
    for (var i = 0; i < RushRoom.maxSeats - 1; i++) {
      await repo.addComputer(room.code, RushLevel.sophomore);
    }
    await expectLater(
      repo.addComputer(room.code, RushLevel.senior),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      repo.invite(room.code, 'ara-dela-cruz'),
      throwsA(isA<RepositoryException>()),
    );
  });

  group('other games (D-37)', () {
    Future<RushRoom> openFor(RoomGame game) => repo.createRoom(
      quizId: sampleQuizId,
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.quick,
      game: game,
    );

    test('a new room is for Semester Rush unless the host says', () async {
      expect((await open()).game, RoomGame.semesterRush);
      expect((await openFor(RoomGame.streakRace)).game, RoomGame.streakRace);
    });

    test('a Quiz Battle room is one on one, without computers', () async {
      final room = await openFor(RoomGame.quizBattle);
      expect(room.isFull, isFalse);
      expect(room.canStart, isFalse);
      await expectLater(
        repo.addComputer(room.code, RushLevel.senior),
        throwsA(isA<RepositoryException>()),
      );
      final held = await repo.invite(room.code, 'ara-dela-cruz');
      expect(held.isFull, isTrue);
      await expectLater(
        repo.invite(room.code, 'eya-santos'),
        throwsA(isA<RepositoryException>()),
      );
      await waits.releaseAll();
      final ready = await repo.watchRoom(room.code).first;
      expect(statesOf(ready)['ara-dela-cruz'], RushSeatState.ready);
      expect(ready.canStart, isTrue);
      final started = await repo.start(room.code);
      expect(started.status, RushRoomStatus.playing);
      expect(started.game, RoomGame.quizBattle);
    });

    test('a race room takes up to six friends, without computers', () async {
      final room = await openFor(RoomGame.streakRace);
      await expectLater(
        repo.addComputer(room.code, RushLevel.freshman),
        throwsA(isA<RepositoryException>()),
      );
      for (final id in [
        'ara-dela-cruz',
        'joshua-reyes',
        'eya-santos',
        'jomar-villanueva',
        'bea-lim',
      ]) {
        await repo.invite(room.code, id);
      }
      final full = await repo.watchRoom(room.code).first;
      expect(full.taken, hasLength(RoomGame.streakRace.maxSeats));
      expect(full.isFull, isTrue);
      await waits.releaseAll();
      final after = await repo.watchRoom(room.code).first;
      expect(after.isFull, isFalse, reason: 'Bea declined');
      expect(after.game, RoomGame.streakRace);
    });

    test('a Summit Climb room is a rope of 3: friends or computers '
        '(D-52)', () async {
      final room = await openFor(RoomGame.summitClimb);
      expect(room.canStart, isFalse);
      await repo.addComputer(room.code, RushLevel.sophomore);
      final held = await repo.invite(room.code, 'ara-dela-cruz');
      expect(held.taken, hasLength(3));
      expect(held.isFull, isTrue);
      await expectLater(
        repo.addComputer(room.code, RushLevel.senior),
        throwsA(isA<RepositoryException>()),
      );
      await waits.releaseAll();
      final ready = await repo.watchRoom(room.code).first;
      expect(statesOf(ready)['ara-dela-cruz'], RushSeatState.ready);
      expect(ready.canStart, isTrue);
      expect((await repo.start(room.code)).game, RoomGame.summitClimb);
    });

    test("Ara's invite is to a Semester Rush room", () async {
      final invites = await repo.fetchInvites();
      expect(invites.single.game, RoomGame.semesterRush);
      final room = await repo.joinRoom(invites.single.code);
      expect(room.game, invites.single.game);
    });
  });

  test(
    'the host takes seats back; an answer after it changes nothing',
    () async {
      final room = await open();
      await repo.invite(room.code, 'ara-dela-cruz');
      await repo.addComputer(room.code, RushLevel.senior);
      var now = await repo.removeSeat(room.code, 'ara-dela-cruz');
      now = await repo.removeSeat(room.code, 'computer-1');
      expect(now.seats.map((s) => s.id), [sampleUser.id]);
      await waits.releaseAll();
      final seen = await repo.watchRoom(room.code).first;
      expect(seen.seats.map((s) => s.id), [sampleUser.id]);
      final same = await repo.removeSeat(room.code, sampleUser.id);
      expect(same.seats, hasLength(1), reason: "the host's seat stays");
      await expectLater(
        repo.removeSeat(room.code, 'nobody'),
        throwsA(isA<RepositoryException>()),
      );
    },
  );

  test('the host sets the length', () async {
    final room = await open();
    final full = await repo.setLength(room.code, RushLength.full);
    expect(full.length, RushLength.full);
  });

  test('start needs everyone in ready; it drops invites still out', () async {
    final room = await open();
    await expectLater(
      repo.start(room.code),
      throwsA(isA<RepositoryException>()),
    );
    await repo.addComputer(room.code, RushLevel.sophomore);
    await repo.invite(room.code, 'jomar-villanueva');
    final started = await repo.start(room.code);
    expect(started.status, RushRoomStatus.playing);
    expect(statesOf(started), {
      sampleUser.id: RushSeatState.playing,
      'computer-1': RushSeatState.playing,
    });
    await waits.releaseAll();
    final later = await repo.watchRoom(room.code).first;
    expect(later.seatOf('jomar-villanueva'), isNull);
    await expectLater(
      repo.start(room.code),
      throwsA(isA<RepositoryException>()),
    );
  });

  test(
    'joining the sample room; its host starts once the student is ready',
    () async {
      final room = await repo.joinRoom(sampleRushRoomCode);
      expect(room.iAmHost, isFalse);
      expect(room.host.name, 'Joshua Reyes');
      expect(room.me!.state, RushSeatState.joined);
      expect(room.canStart, isFalse);

      final ready = await repo.setReady(sampleRushRoomCode, ready: true);
      expect(ready.me!.state, RushSeatState.ready);
      expect(ready.canStart, isTrue);
      final seen = <RushRoom>[];
      final sub = repo.watchRoom(sampleRushRoomCode).listen(seen.add);
      addTearDown(sub.cancel);
      await waits.releaseAll();
      expect(seen.last.status, RushRoomStatus.playing);
      expect(seen.last.me!.state, RushSeatState.playing);
    },
  );

  test('the sample host waits when the student is no longer ready', () async {
    await repo.joinRoom(sampleRushRoomCode);
    await repo.setReady(sampleRushRoomCode, ready: true);
    final notReady = await repo.setReady(sampleRushRoomCode, ready: false);
    expect(notReady.me!.state, RushSeatState.joined);
    await waits.releaseAll();
    final room = await repo.watchRoom(sampleRushRoomCode).first;
    expect(room.status, RushRoomStatus.open);
  });

  test(
    'a guest cannot change the room; joining twice keeps one seat',
    () async {
      await repo.joinRoom(sampleRushRoomCode);
      final twice = await repo.joinRoom(sampleRushRoomCode);
      expect(twice.seats.where((s) => s.isMe), hasLength(1));
      for (final call in <Future<Object?> Function()>[
        () => repo.invite(sampleRushRoomCode, 'eya-santos'),
        () => repo.addComputer(sampleRushRoomCode, RushLevel.senior),
        () => repo.removeSeat(sampleRushRoomCode, 'ara-dela-cruz'),
        () => repo.setLength(sampleRushRoomCode, RushLength.full),
        () => repo.start(sampleRushRoomCode),
      ]) {
        await expectLater(call(), throwsA(isA<RepositoryException>()));
      }
    },
  );

  test('wrong codes: unknown or closed', () async {
    await expectLater(
      repo.joinRoom('NOPE2'),
      throwsA(isA<RepositoryException>()),
    );
    final room = await open();
    await repo.leave(room.code);
    final closed = await repo.watchRoom(room.code).first;
    expect(closed.status, RushRoomStatus.closed);
    await expectLater(
      repo.joinRoom(room.code),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      repo.watchRoom('NOPE2').first,
      throwsA(isA<RepositoryException>()),
    );
  });

  test('a guest who leaves keeps a left seat and can come back', () async {
    await repo.joinRoom(sampleRushRoomCode);
    await repo.leave(sampleRushRoomCode);
    final left = await repo.watchRoom(sampleRushRoomCode).first;
    expect(left.me!.state, RushSeatState.left);
    expect(left.status, RushRoomStatus.open);
    final back = await repo.joinRoom(sampleRushRoomCode);
    expect(back.me!.state, RushSeatState.joined);
    expect(back.seats.where((s) => s.isMe), hasLength(1));
  });

  test("Ara's invite: listed, gone once joined or declined", () async {
    final invites = await repo.fetchInvites();
    expect(invites, hasLength(1));
    expect(invites.single.code, sampleRushInviteCode);
    expect(invites.single.fromName, 'Ara Dela Cruz');
    expect(invites.single.quizTitle, 'Intro to Computing Quiz');
    expect(invites.single.length, RushLength.full);

    await repo.declineInvite(sampleRushInviteCode);
    expect(await repo.fetchInvites(), isEmpty);

    final again = FakeRushRoomRepository(FakeConfig.instant, wait: waits.call);
    await again.joinRoom(sampleRushInviteCode);
    expect(await again.fetchInvites(), isEmpty);
  });

  test('the empty scenario: no sample rooms, no invites', () async {
    final empty = FakeRushRoomRepository(_empty, wait: waits.call);
    expect(await empty.fetchInvites(), isEmpty);
    await expectLater(
      empty.joinRoom(sampleRushRoomCode),
      throwsA(isA<RepositoryException>()),
    );
    final room = await empty.createRoom(
      quizId: sampleQuizId,
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.full,
    );
    expect(room.length, RushLength.full);
  });

  test('the error scenario: calls fail, a watch ends with the error', () async {
    final broken = FakeRushRoomRepository(_error, wait: waits.call);
    await expectLater(
      broken.createRoom(
        quizId: sampleQuizId,
        quizTitle: 'Intro to Computing Quiz',
        length: RushLength.quick,
      ),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      broken.fetchInvites(),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      broken.watchRoom(sampleRushRoomCode).first,
      throwsA(isA<RepositoryException>()),
    );
  });

  group('at the table', () {
    /// A started room: the student, Ara, Eya, Jomar and a computer (Bea
    /// declined and was dropped).
    Future<String> table() async {
      repo = FakeRushRoomRepository(
        FakeConfig.instant,
        wait: waits.call,
        random: Random(3),
      );
      final room = await open();
      for (final id in [
        'ara-dela-cruz',
        'eya-santos',
        'jomar-villanueva',
        'bea-lim',
      ]) {
        await repo.invite(room.code, id);
      }
      await repo.addComputer(room.code, RushLevel.senior);
      await waits.releaseAll();
      final started = await repo.start(room.code);
      expect(started.players, hasLength(5));
      return room.code;
    }

    RushRequest ask(
      String id, {
      int round = 1,
      int seconds = 20,
      String difficulty = 'medium',
      bool typed = false,
    }) => RushRequest(
      playerId: id,
      kind: RushRequestKind.answer,
      round: round,
      limit: Duration(seconds: seconds),
      options: const ['A', 'B', 'C', 'D'],
      difficulty: difficulty,
      typed: typed,
      correctOption: 2,
      rightText: 'binary',
    );

    Future<RushReply?> reply(String code, RushRequest request) async {
      final reply = repo.request(code, request);
      await waits.releaseAll();
      return reply;
    }

    test('a person answers at their own pace and rate', () async {
      final code = await table();
      var rights = 0;
      const tries = 200;
      for (var i = 0; i < tries; i++) {
        final r = (await reply(code, ask('ara-dela-cruz')))!;
        expect(r.took.inSeconds, inInclusiveRange(2, 8));
        expect(r.option, inInclusiveRange(0, 3));
        if (r.option == 2) rights++;
      }
      // Ara answers right 80 % of the time on Medium.
      expect(rights / tries, inInclusiveRange(0.7, 0.9));
    });

    test('a typed answer is the expected text or a wrong one', () async {
      final code = await table();
      final texts = {
        for (var i = 0; i < 40; i++)
          (await reply(code, ask('ara-dela-cruz', typed: true)))!.text,
      };
      expect(texts, {'binary', sampleRushWrongText});
    });

    test('past the limit a person runs out of time', () async {
      final code = await table();
      // Jomar takes 5 to 16 seconds.
      final request = repo.request(code, ask('jomar-villanueva', seconds: 4));
      await pumpEventQueue();
      expect(waits.pending.single.$1, const Duration(seconds: 4));
      await waits.releaseAll();
      expect(await request, isNull);
    });

    test('choices follow what a computer would do', () async {
      final code = await table();
      const suggested = RushReply(choice: 'hard', item: 'extraDie');
      final turn = await reply(
        code,
        const RushRequest(
          playerId: 'ara-dela-cruz',
          kind: RushRequestKind.turn,
          round: 1,
          limit: Duration(seconds: 10),
          options: ['easy', 'medium', 'hard'],
          suggested: suggested,
        ),
      );
      expect(turn!.choice, 'hard');
      expect(turn.item, 'extraDie');
      expect(turn.took, greaterThan(Duration.zero));
      final shop = await reply(
        code,
        const RushRequest(
          playerId: 'ara-dela-cruz',
          kind: RushRequestKind.shop,
          round: 1,
          limit: Duration(seconds: 15),
          options: ['credit', 'shield'],
          suggested: RushReply(buys: ['credit']),
        ),
      );
      expect(shop!.buys, ['credit']);
      final pick = await reply(
        code,
        const RushRequest(
          playerId: 'ara-dela-cruz',
          kind: RushRequestKind.pick,
          round: 1,
          limit: Duration(seconds: 10),
          options: ['eya-santos'],
        ),
      );
      expect(pick!.choice, 'eya-santos');
      // A vote among named choices, such as Summit Climb's gear (D-52).
      const gear = ['rope', 'lantern', 'tent'];
      for (var i = 0; i < 20; i++) {
        final vote = await reply(
          code,
          const RushRequest(
            playerId: 'ara-dela-cruz',
            kind: RushRequestKind.pick,
            round: 1,
            limit: Duration(seconds: 15),
            options: gear,
          ),
        );
        expect(gear, contains(vote!.choice));
      }
    });

    test('Eya leaves in round 5', () async {
      final code = await table();
      expect(await reply(code, ask('eya-santos', round: 4)), isNotNull);
      expect(await reply(code, ask('eya-santos', round: 5)), isNull);
      final room = await repo.watchRoom(code).first;
      expect(room.seatOf('eya-santos')!.state, RushSeatState.left);
      expect(await reply(code, ask('eya-santos', round: 6)), isNull);
    });

    test('Jomar drifts in round 3, is marked away, and comes back', () async {
      final code = await table();
      expect(await reply(code, ask('jomar-villanueva', round: 2)), isNotNull);
      final drifting = repo.request(code, ask('jomar-villanueva', round: 3));
      await pumpEventQueue();
      expect(waits.pending.single.$1, const Duration(seconds: 20));
      await waits.releaseAll();
      expect(await drifting, isNull);

      final away = await repo.setAway(code, 'jomar-villanueva', away: true);
      expect(away.seatOf('jomar-villanueva')!.state, RushSeatState.away);
      final seen = <RushRoom>[];
      final sub = repo.watchRoom(code).listen(seen.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      expect(
        repo.request(code, ask('jomar-villanueva', round: 3)),
        completion(isNull),
      );
      await waits.releaseAll();
      expect(
        seen.last.seatOf('jomar-villanueva')!.state,
        RushSeatState.playing,
      );
      expect(await reply(code, ask('jomar-villanueva', round: 4)), isNotNull);
    });

    test('no request reaches a computer, the student or a stranger', () async {
      final code = await table();
      expect(await reply(code, ask('computer-1')), isNull);
      expect(await reply(code, ask(sampleUser.id)), isNull);
      expect(await reply(code, ask('nobody')), isNull);
      expect(waits.pending, isEmpty);
    });

    test('the student stays away until they say they are back', () async {
      final code = await table();
      final away = await repo.setAway(code, sampleUser.id, away: true);
      expect(away.me!.state, RushSeatState.away);
      await waits.releaseAll();
      final still = await repo.watchRoom(code).first;
      expect(still.me!.state, RushSeatState.away);
      final back = await repo.setAway(code, sampleUser.id, away: false);
      expect(back.me!.state, RushSeatState.playing);
    });

    test('away changes nothing outside a match or for someone gone', () async {
      final room = await open();
      final same = await repo.setAway(room.code, sampleUser.id, away: true);
      expect(same.me!.state, RushSeatState.ready);
      await expectLater(
        repo.setAway(room.code, 'nobody', away: true),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('finish ends the match', () async {
      final code = await table();
      final done = await repo.finish(code);
      expect(done.status, RushRoomStatus.finished);
    });

    test('play again: the room opens with everyone still in it', () async {
      final code = await table();
      await reply(code, ask('eya-santos', round: 5)); // Eya leaves.
      await repo.setAway(code, 'jomar-villanueva', away: true);
      await repo.finish(code);
      final again = await repo.playAgain(code);

      expect(again.status, RushRoomStatus.open);
      expect(statesOf(again), {
        sampleUser.id: RushSeatState.ready,
        'ara-dela-cruz': RushSeatState.joined,
        'jomar-villanueva': RushSeatState.joined,
        'computer-1': RushSeatState.ready,
      });
      expect(again.canStart, isFalse);

      // The people get ready again; then the host can start.
      await waits.releaseAll();
      final ready = await repo.watchRoom(code).first;
      expect(ready.status, RushRoomStatus.open);
      expect(ready.canStart, isTrue);
      expect((await repo.start(code)).status, RushRoomStatus.playing);
    });

    test('play again twice, on an unknown room, on a closed one', () async {
      final code = await table();
      await repo.finish(code);
      final again = await repo.playAgain(code);
      expect(
        statesOf(await repo.playAgain(code)),
        statesOf(again),
        reason: 'asking twice changes nothing',
      );
      await expectLater(
        repo.playAgain('NOPE2'),
        throwsA(isA<RepositoryException>()),
      );
      await repo.leave(code); // The host leaves: the room closes.
      await expectLater(
        repo.playAgain(code),
        throwsA(isA<RepositoryException>()),
      );
    });

    test("in a sample host's room the host starts again", () async {
      final room = await repo.joinRoom(sampleRushRoomCode);
      expect(room.me!.state, RushSeatState.joined);
      await repo.setReady(sampleRushRoomCode, ready: true);
      await waits.releaseAll();
      expect(
        (await repo.watchRoom(sampleRushRoomCode).first).status,
        RushRoomStatus.playing,
      );
      await repo.finish(sampleRushRoomCode);

      final again = await repo.playAgain(sampleRushRoomCode);
      expect(again.status, RushRoomStatus.open);
      expect(again.me!.state, RushSeatState.joined);
      expect(again.seatOf('joshua-reyes')!.state, RushSeatState.ready);
      await repo.setReady(sampleRushRoomCode, ready: true);
      await waits.releaseAll();
      expect(
        (await repo.watchRoom(sampleRushRoomCode).first).status,
        RushRoomStatus.playing,
      );
    });

    test('no play again for someone who left the match', () async {
      final room = await repo.joinRoom(sampleRushRoomCode);
      expect(room.me, isNotNull);
      await repo.setReady(sampleRushRoomCode, ready: true);
      await waits.releaseAll();
      await repo.leave(sampleRushRoomCode);
      await repo.finish(sampleRushRoomCode);
      await expectLater(
        repo.playAgain(sampleRushRoomCode),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('the error scenario: a request fails', () async {
      final broken = FakeRushRoomRepository(_error, wait: waits.call);
      await expectLater(
        broken.request(sampleRushRoomCode, ask('ara-dela-cruz')),
        throwsA(isA<RepositoryException>()),
      );
    });
  });
}
