import 'dart:async';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Summit Climb with friends (D-52): the rope from the room's seats, the
/// people's answers and camp votes through the room, a friend pulling you
/// up, asking a person, someone going away, and leaving.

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

/// The room's people answer and vote as the test says, after a wait the
/// test ends.
class _Scripted extends FakeRushRoomRepository {
  _Scripted(super.config, {super.wait});

  late _Waits waits;

  /// How [playerId] answers question [round]: true right, false wrong,
  /// null no reply.
  bool? Function(String playerId, int round) answers = (_, _) => true;

  /// The gear [playerId] votes for (by name); null no reply.
  String? Function(String playerId) votes = (_) => 'lantern';

  final asked = <(String, RushRequestKind, int)>[];

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    asked.add((request.playerId, request.kind, request.round));
    await waits(Duration.zero);
    if (request.kind == RushRequestKind.pick) {
      final choice = votes(request.playerId);
      return choice == null ? null : RushReply(choice: choice);
    }
    final right = answers(request.playerId, request.round);
    if (right == null) return null;
    final correct = request.correctOption!;
    return RushReply(option: right ? correct : (correct == 0 ? 1 : 0));
  }
}

/// Dice that leave the deck in order, keep the computer classmates wrong
/// and make them vote Tent.
final class _Dice implements SummitDice {
  bool Function(double p) roll = (_) => false;

  @override
  bool chance(double p) => roll(p);

  @override
  int below(int n) => n - 1;
}

const _ara = 'ara-dela-cruz';
const _joshua = 'joshua-reyes';
const _mika = 'mika-ramos';

late _Waits _waits;
late _Scripted _rooms;
late _Dice _dice;

/// A Summit room with [friends] invited and [computers] added, in that
/// order, started.
Future<RushRoom> _room(List<String> friends, {int computers = 0}) async {
  _waits = _Waits();
  _rooms = _Scripted(FakeConfig.instant, wait: _waits.call)..waits = _waits;
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    game: RoomGame.summitClimb,
  );
  for (final id in friends) {
    await _rooms.invite(room.code, id);
  }
  for (var i = 0; i < computers; i++) {
    await _rooms.addComputer(room.code, RushLevel.sophomore);
  }
  await _waits.releaseAll();
  return _rooms.start(room.code);
}

/// A climb in a room with [friends] and [computers].
Future<(ProviderContainer, String)> _climbIn(
  List<String> friends, {
  int computers = 0,
}) async {
  final room = await _room(friends, computers: computers);
  _dice = _Dice();
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
      summitDiceProvider.overrideWithValue(_dice),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  final provider = summitRoomClimbControllerProvider(room.code);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  await pumpEventQueue();
  return (container, room.code);
}

SummitClimbState _state(ProviderContainer c, String code) =>
    c.read(summitRoomClimbControllerProvider(code)).requireValue;
SummitClimbController _ctl(ProviderContainer c, String code) =>
    c.read(summitRoomClimbControllerProvider(code).notifier);

int _wrongOf(SummitClimbState s) {
  final q = s.question;
  return [
    for (var i = 0; i < q.options.length; i++)
      if (i != q.correctIndex && !s.hidden.contains(i)) i,
  ].first;
}

/// You answer; the people's replies come; the climb moves on.
Future<void> _play(
  ProviderContainer c,
  String code, {
  required bool right,
}) async {
  final s = _state(c, code);
  _ctl(c, code).answer(right ? s.question.correctIndex : _wrongOf(s));
  await _waits.releaseAll();
  await _ctl(c, code).next();
  await pumpEventQueue();
}

void main() {
  group('the rope from the room', () {
    test('people by first name, then computer classmates in owls', () async {
      final room = await _room([_ara], computers: 1);
      final team = SummitClimbController.teamOf(room);
      expect(team.map((m) => m.id), [_ara, 'computer-1']);
      expect(team.first.name, 'Ara');
      expect(team.first.isPerson, isTrue);
      expect(team.first.look, isNull, reason: 'their own owl, from profile');
      expect(team.last.isPerson, isFalse);
      expect(team.last.name, room.seatOf('computer-1')!.name);
      expect(team.last.accuracy, RushLevel.sophomore.accuracy);
      expect(team.last.look, SummitMate.mika.look);
    });

    test('two computer classmates wear Mika and Jun', () async {
      final room = await _room(const [], computers: 2);
      final team = SummitClimbController.teamOf(room);
      expect(team.map((m) => m.look), [
        SummitMate.mika.look,
        SummitMate.jun.look,
      ]);
    });

    test('a rope of two is filled with Jun when a friend is called '
        'Mika', () async {
      final room = await _room([_mika]);
      final team = SummitClimbController.teamOf(room);
      expect(team.map((m) => m.name), ['Mika', SummitMate.jun.label]);
      expect(team.last.id, SummitMate.jun.name);
      expect(team.last.isPerson, isFalse);
    });
  });

  test('everyone climbs the first question; the people are asked', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    final s = _state(c, code);
    expect(s.online, isTrue);
    expect(s.hostId, SummitClimbState.you);
    expect(s.team.map((m) => m.id), [_ara, 'computer-1']);
    expect(s.pending, {_ara});
    expect(_rooms.asked, [(_ara, RushRequestKind.answer, 1)]);
    expect(s.mateAnswered(_ara), isFalse);

    _ctl(c, code).answer(s.question.correctIndex);
    expect(_state(c, code).answered, isTrue);
    expect(_state(c, code).done, isFalse, reason: 'Ara has not answered');

    await _waits.releaseAll();
    final heard = _state(c, code);
    expect(heard.pending, isEmpty);
    expect(heard.done, isTrue);
    expect(heard.mateRight[_ara], isTrue);
    expect(heard.mateOption[_ara], heard.question.correctIndex);

    await _ctl(c, code).next();
    final up = _state(c, code);
    expect(up.step, 1);
    expect(up.mateRightCount[_ara], 1);
    await pumpEventQueue();
    expect(_rooms.asked.last, (_ara, RushRequestKind.answer, 2));
  });

  test('time runs out on someone who does not answer', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    _rooms.answers = (_, _) => null;
    final s = _state(c, code);
    _ctl(c, code).answer(s.question.correctIndex);
    for (var i = 0; i < s.secondsLeft; i++) {
      _ctl(c, code).tick();
    }
    final closed = _state(c, code);
    expect(closed.pending, isEmpty);
    expect(closed.done, isTrue);
    expect(closed.mateRight[_ara], isFalse);
  });

  test('missing two replies in a row makes them away; a computer climbs '
      'for them, and they come back', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    _rooms.answers = (_, _) => null;
    final seen = <RushSeatState>[];
    final watch = _rooms.watchRoom(code).listen((room) {
      final state = room.seatOf(_ara)!.state;
      if (seen.isEmpty || seen.last != state) seen.add(state);
    });
    addTearDown(watch.cancel);
    await _play(c, code, right: true);
    expect(seen, isNot(contains(RushSeatState.away)), reason: 'one miss');
    // The second miss marks Ara away; she is back after a while.
    await _play(c, code, right: true);
    await pumpEventQueue();
    expect(seen, [
      RushSeatState.playing,
      RushSeatState.away,
      RushSeatState.playing,
    ]);
    expect(_state(c, code).away, isEmpty);
  });

  test('going away mid-question: a computer answers in their place', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    _dice.roll = (_) => true;
    expect(_state(c, code).pending, {_ara});
    await _rooms.setAway(code, _ara, away: true);
    await pumpEventQueue();
    final s = _state(c, code);
    expect(s.away, {_ara});
    expect(s.pending, isEmpty);
    expect(s.mateRight[_ara], isTrue, reason: 'the stand-in rolled');
    expect(s.answersThemselves(s.mateOf(_ara)!), isFalse);
  });

  test('a friend pulls you up when you slip', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    await _play(c, code, right: false);
    final slipped = _state(c, code);
    expect(slipped.slip?.isYou, isTrue);
    expect(slipped.ask, SummitAsk.pull);
    expect(slipped.pending, {_ara}, reason: 'Ara pulls too');

    await _play(c, code, right: false);
    final up = _state(c, code);
    expect(up.slip, isNull);
    expect(up.rope, SummitClimbRules.rope, reason: 'Ara got it right');
    expect(up.news, SummitNews.pulledUp);
    expect(up.newsWho, _ara);
    expect(up.newsAbout, SummitClimbState.you);
    expect(up.mateRescues[_ara], 1);
  });

  test('asking the team asks the person with the best record', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    _ctl(c, code).askTeam();
    final asking = _state(c, code);
    expect(asking.asking, _ara);
    expect(asking.suggestion, isNull);
    expect(asking.canAsk, isFalse, reason: 'once a leg');

    await _waits.releaseAll();
    final told = _state(c, code);
    expect(told.asking, isNull);
    expect(told.suggestion, (_ara, told.question.correctIndex));
  });

  test('an answer already in is suggested at once', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    await _waits.releaseAll();
    _ctl(c, code).askTeam();
    final s = _state(c, code);
    expect(s.asking, isNull);
    expect(s.suggestion, (_ara, s.question.correctIndex));
  });

  group('camp votes', () {
    Future<(ProviderContainer, String)> atCamp({
      List<String> friends = const [_ara],
      int computers = 1,
    }) async {
      final (c, code) = await _climbIn(friends, computers: computers);
      while (_state(c, code).phase == SummitPhase.question) {
        await _play(c, code, right: true);
      }
      expect(_state(c, code).phase, SummitPhase.camp);
      return (c, code);
    }

    test(
      'the people vote through the room; a tie goes the host\'s way',
      () async {
        final (c, code) = await atCamp();
        final camp = _state(c, code);
        expect(camp.pending, {_ara});
        expect(camp.votes, {'computer-1': SummitGear.tent});
        expect(camp.secondsLeft, SummitClimbRules.voteSeconds);
        expect(
          _rooms.asked
              .where((a) => a.$2 == RushRequestKind.pick)
              .map((a) => a.$1),
          [_ara],
        );

        _ctl(c, code).vote(SummitGear.rope);
        expect(_state(c, code).gear, isNull, reason: "Ara's vote is awaited");
        await _waits.releaseAll();
        final geared = _state(c, code);
        expect(geared.votes[_ara], SummitGear.lantern);
        expect(geared.gear, SummitGear.rope, reason: 'one each: the host wins');
      },
    );

    test('the vote closes when its time is up', () async {
      final (c, code) = await atCamp();
      _rooms.votes = (_) => null;
      _ctl(c, code).vote(SummitGear.lantern);
      for (var i = 0; i < SummitClimbRules.voteSeconds; i++) {
        _ctl(c, code).tick();
      }
      final s = _state(c, code);
      expect(s.pending, isEmpty);
      expect(s.gear, isNotNull);
    });

    test('two people outvote you', () async {
      final (c, code) = await atCamp(friends: [_ara, _joshua], computers: 0);
      expect(_state(c, code).pending, {_ara, _joshua});
      _ctl(c, code).vote(SummitGear.rope);
      await _waits.releaseAll();
      expect(_state(c, code).gear, SummitGear.lantern);
    });
  });

  test('leaving the room leaves your seat to a computer', () async {
    final (c, code) = await _climbIn([_ara], computers: 1);
    await _ctl(c, code).leave();
    final room = await _rooms.watchRoom(code).first;
    expect(room.me?.state ?? RushSeatState.left, RushSeatState.left);
  });
}
