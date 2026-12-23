import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_game_repository.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/streak_race_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Streak Run race (D-37): everyone on the same question, the others'
/// replies through the room, the clock, watching once out of lives, the
/// standings, someone leaving, and the end.

/// Waits that end when the test says so.
class _Waits {
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  /// Ends every wait, and those they start, until none is left.
  Future<void> releaseAll() async {
    await pumpEventQueue();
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

/// The room's people answer as the test says: right, wrong, or not at all
/// (null), after a wait the test ends.
class _Scripted extends FakeRushRoomRepository {
  _Scripted(super.config, {super.wait});

  late _Waits waits;

  /// How [playerId] answers: true right, false wrong, null no reply.
  bool? Function(String playerId, int round) script = (_, _) => true;
  final asked = <(String, int)>[];

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    asked.add((request.playerId, request.round));
    await waits(Duration.zero);
    final right = script(request.playerId, request.round);
    if (right == null) return null;
    final correct = request.correctOption!;
    return RushReply(
      option: right ? correct : (correct == 0 ? 1 : 0),
      took: const Duration(seconds: 2),
    );
  }
}

late _Waits _waits;
late FakeRushRoomRepository _rooms;

/// A race room with [friends] in it, started, and a container racing in it.
Future<(ProviderContainer, String)> _race(
  List<String> friends, {
  bool scripted = true,
}) async {
  _waits = _Waits();
  if (scripted) {
    _rooms = _Scripted(FakeConfig.instant, wait: _waits.call)..waits = _waits;
  } else {
    _rooms = FakeRushRoomRepository(
      FakeConfig.instant,
      wait: _waits.call,
      random: Random(2),
    );
  }
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    game: RoomGame.streakRace,
  );
  for (final id in friends) {
    await _rooms.invite(room.code, id);
  }
  await _waits.releaseAll();
  await _rooms.start(room.code);
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  final provider = streakRaceControllerProvider(room.code);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  await pumpEventQueue();
  return (container, room.code);
}

StreakRaceState _state(ProviderContainer c, String code) =>
    c.read(streakRaceControllerProvider(code)).requireValue;
StreakRaceController _ctl(ProviderContainer c, String code) =>
    c.read(streakRaceControllerProvider(code).notifier);

_Scripted get _script => _rooms as _Scripted;

int _wrongOf(StreakRaceState race) => race.question.correctIndex == 0 ? 1 : 0;

void main() {
  test('everyone starts on the first question; the others are asked', () async {
    final (c, code) = await _race(['ara-dela-cruz', 'joshua-reyes']);
    final race = _state(c, code);
    expect(race.racers.map((r) => r.name), [
      'You',
      'Ara Dela Cruz',
      'Joshua Reyes',
    ]);
    expect(race.me.isMe, isTrue);
    expect(race.questions, hasLength(sampleIntroComputingQuestions.length));
    expect(race.previousBest, FakeGameRepository.sampleBest);
    expect(race.marks.values.toSet(), {RaceMark.pending});
    expect(race.secondsLeft, StreakRunRules.secondsPerQuestion);
    expect(race.watching, isFalse);
    expect(_script.asked, [('ara-dela-cruz', 1), ('joshua-reyes', 1)]);
  });

  test('the question ends once everyone has answered', () async {
    final (c, code) = await _race(['ara-dela-cruz', 'joshua-reyes']);
    _script.script = (id, _) => id == 'ara-dela-cruz';
    _ctl(c, code).answer(_state(c, code).question.correctIndex);
    var race = _state(c, code);
    expect(race.myMark, RaceMark.right);
    expect(race.me.score, StreakRunRules.pointsFor(1));
    expect(race.questionDone, isFalse);
    expect(race.waitingFor.map((r) => r.id), ['ara-dela-cruz', 'joshua-reyes']);
    await _ctl(c, code).next();
    expect(_state(c, code).index, 0, reason: 'not before everyone answered');

    await _waits.releaseAll();
    race = _state(c, code);
    expect(race.marks['ara-dela-cruz'], RaceMark.right);
    expect(race.marks['joshua-reyes'], RaceMark.wrong);
    expect(race.questionDone, isTrue);
    expect(race.racers[2].lives, StreakRunRules.lives - 1);

    await _ctl(c, code).next();
    await pumpEventQueue();
    race = _state(c, code);
    expect(race.index, 1);
    expect(race.picked, StreakRaceState.noPick);
    expect(race.marks.values.toSet(), {RaceMark.pending});
    expect(_script.asked.where((a) => a.$2 == 2), hasLength(2));
  });

  test('a second answer, or one out of range, changes nothing', () async {
    final (c, code) = await _race(['ara-dela-cruz']);
    final wrong = _wrongOf(_state(c, code));
    _ctl(c, code).answer(99);
    expect(_state(c, code).myMark, RaceMark.pending);
    _ctl(c, code).answer(wrong);
    _ctl(c, code).answer(_state(c, code).question.correctIndex);
    expect(_state(c, code).myMark, RaceMark.wrong);
    expect(_state(c, code).picked, wrong);
    expect(_state(c, code).missed, hasLength(1));
    expect(
      _state(c, code).missed.single.given,
      _state(c, code).question.options[wrong],
    );
  });

  test('the clock running out times out whoever has not answered', () async {
    final (c, code) = await _race(['ara-dela-cruz']);
    for (var i = 1; i < StreakRunRules.secondsPerQuestion; i++) {
      _ctl(c, code).tick();
    }
    expect(_state(c, code).secondsLeft, 1);
    _ctl(c, code).tick();
    var race = _state(c, code);
    expect(race.secondsLeft, 0);
    expect(race.marks.values.toSet(), {RaceMark.timedOut});
    expect(race.me.lives, StreakRunRules.lives - 1);
    expect(race.missed, hasLength(1));
    expect(race.missed.single.given, isNull);

    // Ara's late reply counts for nothing.
    await _waits.releaseAll();
    race = _state(c, code);
    expect(race.marks['ara-dela-cruz'], RaceMark.timedOut);
    expect(race.racers[1].score, 0);
    _ctl(c, code).tick();
    expect(_state(c, code).secondsLeft, 0, reason: 'the question is done');
  });

  test('no reply in time costs a life', () async {
    final (c, code) = await _race(['ara-dela-cruz']);
    _script.script = (_, _) => null;
    _ctl(c, code).answer(_state(c, code).question.correctIndex);
    await _waits.releaseAll();
    final race = _state(c, code);
    expect(race.marks['ara-dela-cruz'], RaceMark.timedOut);
    expect(race.racers[1].lives, StreakRunRules.lives - 1);
  });

  test(
    'out of lives the user watches; the race ends when all are out',
    () async {
      final (c, code) = await _race(['ara-dela-cruz']);
      final ctl = _ctl(c, code);
      // Ara answers the first five right, then none.
      _script.script = (_, round) => round <= 5 ? true : false;
      for (var q = 0; q < StreakRunRules.lives; q++) {
        ctl.answer(_wrongOf(_state(c, code)));
        await _waits.releaseAll();
        await ctl.next();
        await pumpEventQueue();
      }
      var race = _state(c, code);
      expect(race.me.isOut, isTrue);
      expect(race.watching, isTrue);
      expect(race.myMark, isNull);
      expect(race.marks.keys, ['ara-dela-cruz']);
      expect(race.finished, isFalse);

      // Watching: the question ends with Ara's reply alone.
      ctl.answer(race.question.correctIndex);
      expect(_state(c, code).myMark, isNull);
      while (!_state(c, code).finished) {
        await _waits.releaseAll();
        await ctl.next();
        await pumpEventQueue();
      }
      race = _state(c, code);
      final ara = race.racers[1];
      expect(ara.isOut, isTrue);
      expect(ara.rightAnswers, 5);
      expect(race.standings.first.id, 'ara-dela-cruz');
      expect(race.placeOf(race.me), 2);
      expect(race.missed, hasLength(StreakRunRules.lives));
      expect(race.best, FakeGameRepository.sampleBest);
      expect(
        (await _rooms.watchRoom(code).first).status,
        RushRoomStatus.finished,
      );
    },
  );

  test('the last question ends the race; the score is saved', () async {
    final (c, code) = await _race(['ara-dela-cruz']);
    final ctl = _ctl(c, code);
    _script.script = (_, round) => round.isOdd;
    final total = _state(c, code).questions.length;
    for (var q = 0; q < total; q++) {
      final race = _state(c, code);
      if (race.myMark == RaceMark.pending) {
        ctl.answer(race.question.correctIndex);
      }
      await _waits.releaseAll();
      await ctl.next();
      await pumpEventQueue();
    }
    final race = _state(c, code);
    expect(race.finished, isTrue);
    expect(race.me.rightAnswers, total);
    expect(race.me.bestCombo, total);
    expect(race.placeOf(race.me), 1);
    expect(race.xp, race.me.score ~/ StreakRunRules.pointsPerXp);
    expect(race.best, race.me.score);
    expect(race.saveFailed, isFalse);
  });

  test('tied racers share a place; those who left come last', () {
    const a = StreakRacer(id: 'a', name: 'A', score: 100, lives: 2);
    const b = StreakRacer(id: 'b', name: 'B', score: 100, lives: 2);
    const gone = StreakRacer(id: 'c', name: 'C', score: 500, left: true);
    const me = StreakRacer(
      id: 'me',
      name: 'You',
      isMe: true,
      score: 100,
      lives: 1,
    );
    const race = StreakRaceState(
      questions: [],
      racers: [gone, me, a, b],
      previousBest: 0,
    );
    expect(race.standings.map((r) => r.id), ['a', 'b', 'me', 'c']);
    expect(race.placeOf(a), 1);
    expect(race.placeOf(b), 1);
    expect(race.placeOf(me), 3, reason: 'fewer lives left');
    expect(race.placeOf(gone), 4);
  });

  test('someone who leaves the room is out and no longer awaited', () async {
    final (c, code) = await _race([
      'ara-dela-cruz',
      'eya-santos',
    ], scripted: false);
    final ctl = _ctl(c, code);
    // Eya leaves in round 5 (her persona).
    for (var q = 0; q < 5; q++) {
      final race = _state(c, code);
      if (race.racers.firstWhere((r) => r.id == 'eya-santos').lives == 0) {
        fail('Eya ran out of lives before round 5; pick another seed');
      }
      ctl.answer(race.question.correctIndex);
      // The clock ends anyone slow, so the question closes.
      await _waits.releaseAll();
      if (!_state(c, code).questionDone) {
        for (var i = 0; i < StreakRunRules.secondsPerQuestion; i++) {
          ctl.tick();
        }
      }
      if (q < 4) {
        await ctl.next();
        await pumpEventQueue();
      }
    }
    final race = _state(c, code);
    expect(race.index, 4);
    final eya = race.racers.firstWhere((r) => r.id == 'eya-santos');
    expect(eya.left, isTrue);
    expect(eya.isOut, isTrue);
    expect(race.marks.containsKey('eya-santos'), isFalse);
    expect(race.questionDone, isTrue);
    expect(race.standings.last.id, 'eya-santos');
  });

  test('leave and play again go through the room', () async {
    final (c, code) = await _race(['ara-dela-cruz']);
    expect(await _ctl(c, code).playAgain(), isFalse, reason: 'still racing');
    await _ctl(c, code).leave();
    final room = await _rooms.watchRoom(code).first;
    expect(room.me?.state ?? RushSeatState.left, RushSeatState.left);
  });

  test('a room the user is not in fails', () async {
    final rooms = FakeRushRoomRepository(FakeConfig.instant);
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final provider = streakRaceControllerProvider('ZZZZZ');
    container.listen(provider, (_, _) {});
    await expectLater(container.read(provider.future), throwsA(anything));
  });
}
