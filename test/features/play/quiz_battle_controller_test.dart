import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/quiz_battle_controller.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Quiz Battle (D-37): rounds in any type, the faster right answer hits,
/// both wrong or none hits nobody, the clock, a friend who leaves, and the
/// end with its rewards.

/// Waits that end when the test says so.
class _Waits {
  final pending = <Completer<void>>[];

  Future<void> call(Duration delay) {
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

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

/// Ara answers as the test says, taking [took] seconds.
class _Scripted extends FakeRushRoomRepository {
  _Scripted(super.config, {required this.waits}) : super(wait: waits.call);

  final _Waits waits;

  /// True right, false wrong, null no reply.
  bool? right = true;
  int took = 4;
  final asked = <RushRequest>[];

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    asked.add(request);
    await waits(Duration.zero);
    final right = this.right;
    if (right == null) return null;
    final took = Duration(seconds: this.took);
    if (request.typed) {
      return RushReply(text: right ? request.rightText : 'nope', took: took);
    }
    final correct = request.correctOption!;
    return RushReply(
      option: right ? correct : (correct == 0 ? 1 : 0),
      took: took,
    );
  }
}

late _Waits _waits;
late _Scripted _rooms;

/// A battle room with Ara, started, and a container battling in it.
Future<(ProviderContainer, String)> _battle({int seed = 1}) async {
  _waits = _Waits();
  _rooms = _Scripted(FakeConfig.instant, waits: _waits);
  final room = await _rooms.createRoom(
    quizId: sampleQuizId,
    quizTitle: 'Intro to Computing Quiz',
    length: RushLength.quick,
    game: RoomGame.quizBattle,
  );
  await _rooms.invite(room.code, 'ara-dela-cruz');
  await _waits.releaseAll();
  await _rooms.start(room.code);
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      rushRoomRepositoryProvider.overrideWithValue(_rooms),
      quizBattleRandomProvider.overrideWithValue(Random(seed)),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  final provider = quizBattleControllerProvider(room.code);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  await pumpEventQueue();
  return (container, room.code);
}

QuizBattleState _state(ProviderContainer c, String code) =>
    c.read(quizBattleControllerProvider(code)).requireValue;
QuizBattleController _ctl(ProviderContainer c, String code) =>
    c.read(quizBattleControllerProvider(code).notifier);

/// Answers the round on screen, typed or picked.
void _answer(ProviderContainer c, String code, {required bool right}) {
  final round = _state(c, code).round!;
  if (round.isTyped) {
    _ctl(c, code)
      ..type(right ? round.answer : 'not it')
      ..submit();
  } else {
    final wrong = round.correctIndex == 0 ? 1 : 0;
    _ctl(c, code).answer(right ? round.correctIndex : wrong);
  }
}

/// Ticks [seconds] off the clock.
void _wait(ProviderContainer c, String code, int seconds) {
  for (var i = 0; i < seconds; i++) {
    _ctl(c, code).tick();
  }
}

void main() {
  test('the battle starts against the friend, five hearts each', () async {
    final (c, code) = await _battle();
    final b = _state(c, code);
    expect(b.rivalId, 'ara-dela-cruz');
    expect(b.rivalName, 'Ara Dela Cruz');
    expect(b.rivalFirstName, 'Ara');
    expect(b.myHearts, QuizBattleRules.hearts);
    expect(b.rivalHearts, QuizBattleRules.hearts);
    expect(b.roundNo, 1);
    expect(b.round, isNotNull);
    expect(b.canAnswer, isTrue);
    expect(b.secondsLeft, QuizBattleRules.secondsPerRound);
    expect(_rooms.asked.single.round, 1);
    expect(_rooms.asked.single.typed, b.round!.isTyped);
  });

  test('both right: the faster one hits', () async {
    final (c, code) = await _battle();
    _rooms.took = 4;
    _wait(c, code, 2);
    _answer(c, code, right: true);
    expect(_state(c, code).waiting, isTrue);
    expect(_state(c, code).mySeconds, 2);
    await _waits.releaseAll();
    var b = _state(c, code);
    expect(b.outcome, BattleOutcome.youHit);
    expect(b.rivalHearts, QuizBattleRules.hearts - 1);
    expect(b.myHearts, QuizBattleRules.hearts);
    expect(b.strikes, 1);
    expect(b.lastHitByMe, isTrue);
    expect(b.canAnswer, isFalse);

    await _ctl(c, code).next();
    await pumpEventQueue();
    _wait(c, code, 6);
    _answer(c, code, right: true);
    await _waits.releaseAll();
    b = _state(c, code);
    expect(b.roundNo, 2);
    expect(b.outcome, BattleOutcome.rivalHit, reason: 'Ara took 4, you 6');
    expect(b.myHearts, QuizBattleRules.hearts - 1);
    expect(b.lastHitByMe, isFalse);
    expect(b.myRightAnswers, 2);
    expect(b.rivalRightAnswers, 2);
  });

  test('the same second is a tie; nobody is hit', () async {
    final (c, code) = await _battle();
    _wait(c, code, 4);
    _answer(c, code, right: true);
    await _waits.releaseAll();
    final b = _state(c, code);
    expect(b.outcome, BattleOutcome.tie);
    expect((b.myHearts, b.rivalHearts), (5, 5));
    expect(b.strikes, 0);
  });

  test('only one right: that one hits, however slow', () async {
    final (c, code) = await _battle();
    _rooms.right = false;
    _wait(c, code, 15);
    _answer(c, code, right: true);
    await _waits.releaseAll();
    expect(_state(c, code).outcome, BattleOutcome.youHit);

    await _ctl(c, code).next();
    await pumpEventQueue();
    _rooms.right = true;
    _answer(c, code, right: false);
    await _waits.releaseAll();
    final b = _state(c, code);
    expect(b.outcome, BattleOutcome.rivalHit);
    expect(b.missed, hasLength(1));
  });

  test('both wrong, or no reply: nobody is hit', () async {
    final (c, code) = await _battle();
    _rooms.right = null;
    _answer(c, code, right: false);
    await _waits.releaseAll();
    final b = _state(c, code);
    expect(b.outcome, BattleOutcome.bothMissed);
    expect((b.myHearts, b.rivalHearts), (5, 5));
  });

  test('the clock running out counts as no answer', () async {
    final (c, code) = await _battle();
    _wait(c, code, QuizBattleRules.secondsPerRound);
    var b = _state(c, code);
    expect(b.outcome, BattleOutcome.bothMissed);
    expect(b.myRight, isFalse);
    expect(b.missed, hasLength(1));
    // Ara's late reply changes nothing.
    await _waits.releaseAll();
    b = _state(c, code);
    expect(b.outcome, BattleOutcome.bothMissed);
    expect(b.rivalRightAnswers, 0);
    _answer(c, code, right: true);
    expect(_state(c, code).myRight, isFalse);
  });

  test('an empty typed answer is not sent; typing stops after it', () async {
    // Find a typed round.
    for (var seed = 1; seed < 40; seed++) {
      final (c, code) = await _battle(seed: seed);
      final round = _state(c, code).round!;
      if (!round.isTyped) continue;
      _ctl(c, code)
        ..type('   ')
        ..submit();
      expect(_state(c, code).myRight, isNull);
      _ctl(c, code)
        ..type(round.answer.toUpperCase())
        ..submit();
      expect(_state(c, code).myRight, isTrue, reason: 'case is ignored');
      _ctl(c, code).type('more');
      expect(_state(c, code).typed, round.answer.toUpperCase());
      expect(_rooms.asked.single.rightText, round.answer);
      return;
    }
    fail('No typed round in 40 seeds');
  });

  test(
    'rounds come in more than one type and the quiz comes round again',
    () async {
      final (c, code) = await _battle();
      final types = <Object>{};
      final ids = <String>[];
      _rooms.right = false;
      for (var i = 0; i < QuizBattleRules.maxRounds; i++) {
        final b = _state(c, code);
        if (b.finished) break;
        types.add(b.round!.mode);
        ids.add(b.round!.question.id);
        _answer(c, code, right: false);
        await _waits.releaseAll();
        await _ctl(c, code).next();
        await pumpEventQueue();
      }
      expect(types.length, greaterThan(1));
      expect(ids.toSet().length, lessThan(ids.length), reason: 'repeats');
      final b = _state(c, code);
      expect(b.finished, isTrue, reason: 'the rounds ran out');
      expect(b.roundNo, QuizBattleRules.maxRounds);
      expect(b.result, BattleResult.draw);
      expect(b.xp, 0);
    },
  );

  test('five hits win; the room finishes and XP comes in', () async {
    final (c, code) = await _battle();
    _rooms.right = false;
    final before = await c.read(walletProvider.future);
    for (var i = 0; i < QuizBattleRules.hearts; i++) {
      _answer(c, code, right: true);
      await _waits.releaseAll();
      await _ctl(c, code).next();
      await pumpEventQueue();
    }
    final b = _state(c, code);
    expect(b.rivalHearts, 0);
    expect(b.finished, isTrue);
    expect(b.result, BattleResult.won);
    expect(
      b.xp,
      QuizBattleRules.hearts * QuizBattleRules.xpPerRight +
          QuizBattleRules.xpForWin,
    );
    expect(b.saved, isTrue);
    expect(
      (await _rooms.watchRoom(code).first).status,
      RushRoomStatus.finished,
    );
    final after = await c.read(walletProvider.future);
    expect(after.studyPoints, before.studyPoints + b.studyPoints);
  });

  test('losing all hearts loses', () async {
    final (c, code) = await _battle();
    for (var i = 0; i < QuizBattleRules.hearts; i++) {
      _answer(c, code, right: false);
      await _waits.releaseAll();
      await _ctl(c, code).next();
      await pumpEventQueue();
    }
    final b = _state(c, code);
    expect(b.finished, isTrue);
    expect(b.result, BattleResult.lost);
    expect(b.xp, 0);
  });

  test('a friend who leaves loses the battle', () async {
    final (c, code) = await _battle();
    _rooms.right = null;
    await _rooms.removeSeat(code, 'ara-dela-cruz');
    await _waits.releaseAll();
    final b = _state(c, code);
    expect(b.rivalLeft, isTrue);
    expect(b.finished, isTrue);
    expect(b.result, BattleResult.won);
  });

  test('a room without a friend in it fails', () async {
    final rooms = FakeRushRoomRepository(FakeConfig.instant);
    final room = await rooms.createRoom(
      quizId: sampleQuizId,
      quizTitle: 'Intro to Computing Quiz',
      length: RushLength.quick,
      game: RoomGame.quizBattle,
    );
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        rushRoomRepositoryProvider.overrideWithValue(rooms),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final provider = quizBattleControllerProvider(room.code);
    container.listen(provider, (_, _) {});
    await expectLater(container.read(provider.future), throwsA(anything));
  });
}
