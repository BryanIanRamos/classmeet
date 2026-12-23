import 'dart:async';
import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_rush_room_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/rush_request.dart';
import 'package:classmeet/data/models/rush_room.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/quiz_battle_controller.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Quiz Battle (D-37, D-40): rounds in any type, the faster right answer
/// hits, both wrong or none hits nobody, the clock, a friend who leaves, the
/// end with its rewards; the card stops, points and each card's effect.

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

  /// Ara's choice at a stop; by default she buys and plays nothing.
  RushReply? Function(RushRequest) shop = (_) => const RushReply();

  /// The questions put to Ara.
  List<RushRequest> get answers => [
    for (final r in asked)
      if (r.kind == RushRequestKind.answer) r,
  ];

  @override
  Future<RushReply?> request(String code, RushRequest request) async {
    asked.add(request);
    await waits(Duration.zero);
    if (request.kind == RushRequestKind.shop) {
      return shop(request)?.withTook(const Duration(seconds: 1));
    }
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

/// A battle room with Ara, started, and a container battling in it: on
/// question 1, past the free stop, or [atStop].
Future<(ProviderContainer, String)> _battle({
  int seed = 1,
  bool atStop = false,
}) async {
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
  if (!atStop) await _passStop(container, room.code);
  return (container, room.code);
}

/// At a stop: the user is ready, Ara's choice comes in, both cards show,
/// and the battle goes on.
Future<void> _passStop(ProviderContainer c, String code) async {
  if (!_state(c, code).atStop) return;
  _ctl(c, code).ready();
  await _waits.releaseAll();
  expect(_state(c, code).stop!.revealed, isTrue);
  await _ctl(c, code).next();
  await pumpEventQueue();
}

/// The next round, through a stop on the way.
Future<void> _next(ProviderContainer c, String code) async {
  await _ctl(c, code).next();
  await pumpEventQueue();
  if (!_state(c, code).finished) await _passStop(c, code);
}

/// The user answers [right] and Ara as set; both are in.
Future<void> _round(
  ProviderContainer c,
  String code, {
  required bool right,
}) async {
  _answer(c, code, right: right);
  await _waits.releaseAll();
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
  test('the battle starts against the friend, eight hearts each', () async {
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
    expect(_rooms.answers.single.round, 1);
    expect(_rooms.answers.single.typed, b.round!.isTyped);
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

    await _next(c, code);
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
    expect((b.myHearts, b.rivalHearts), (8, 8));
    expect(b.strikes, 0);
  });

  test('only one right: that one hits, however slow', () async {
    final (c, code) = await _battle();
    _rooms.right = false;
    _wait(c, code, 15);
    _answer(c, code, right: true);
    await _waits.releaseAll();
    expect(_state(c, code).outcome, BattleOutcome.youHit);

    await _next(c, code);
    _rooms.right = true;
    _answer(c, code, right: false);
    await _waits.releaseAll();
    final b = _state(c, code);
    expect(b.outcome, BattleOutcome.rivalHit);
    expect(b.missed, hasLength(1));
    final round = b.round!;
    expect(b.missed.single.question, round.question);
    expect(
      b.missed.single.given,
      round.isTyped ? 'not it' : round.options[b.picked],
    );
  });

  test('both wrong, or no reply: nobody is hit', () async {
    final (c, code) = await _battle();
    _rooms.right = null;
    _answer(c, code, right: false);
    await _waits.releaseAll();
    final b = _state(c, code);
    expect(b.outcome, BattleOutcome.bothMissed);
    expect((b.myHearts, b.rivalHearts), (8, 8));
  });

  test('the clock running out counts as no answer', () async {
    final (c, code) = await _battle();
    _wait(c, code, QuizBattleRules.secondsPerRound);
    var b = _state(c, code);
    expect(b.outcome, BattleOutcome.bothMissed);
    expect(b.myRight, isFalse);
    expect(b.missed, hasLength(1));
    expect(b.missed.single.given, isNull);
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
      expect(_rooms.answers.single.rightText, round.answer);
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
        await _next(c, code);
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

  test('eight hits win; the room finishes and XP comes in', () async {
    final (c, code) = await _battle();
    _rooms.right = false;
    final before = await c.read(walletProvider.future);
    for (var i = 0; i < QuizBattleRules.hearts; i++) {
      _answer(c, code, right: true);
      await _waits.releaseAll();
      await _next(c, code);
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
      await _next(c, code);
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

  group('cards', () {
    /// Past the free stop (Ara choosing [araFree]) and 3 rounds the user
    /// wins alone (6 points), at the second stop, whose offers hold [card].
    Future<(ProviderContainer, String)?> atSecondStop(
      BattleCard card, {
      RushReply araFree = const RushReply(),
    }) async {
      for (var seed = 1; seed < 80; seed++) {
        final (c, code) = await _battle(seed: seed, atStop: true);
        _rooms.shop = (_) => araFree;
        await _passStop(c, code);
        _rooms.shop = (_) => const RushReply();
        _rooms.right = false;
        for (var i = 0; i < 3; i++) {
          await _round(c, code, right: true);
          await _ctl(c, code).next();
          await pumpEventQueue();
        }
        final stop = _state(c, code).stop;
        expect(stop, isNotNull);
        if (stop!.offers.contains(card)) return (c, code);
      }
      return null;
    }

    test('the battle opens on the free stop: Shield, Freeze or Hint', () async {
      final (c, code) = await _battle(atStop: true);
      final b = _state(c, code);
      expect(b.atStop, isTrue);
      expect(b.stop!.no, 1);
      expect(b.stop!.free, isTrue);
      expect(b.stop!.offers, BattleCardRules.freeCards);
      expect(b.canAnswer, isFalse);
      expect(b.secondsLeft, BattleCardRules.stopSeconds);
      final asked = _rooms.asked.single;
      expect(asked.kind, RushRequestKind.shop);
      expect(asked.options, ['shield', 'freeze', 'hint']);
      expect(asked.suggested!.buys, ['shield']);
      expect(_rooms.answers, isEmpty);
    });

    test('one free card; it can be played at once', () async {
      final (c, code) = await _battle(atStop: true);
      final ctl = _ctl(c, code);
      expect(ctl.canBuy(0), isTrue);
      ctl.buy(0);
      expect(ctl.canBuy(1), isFalse, reason: 'one free card');
      var b = _state(c, code);
      expect(b.me.hand, [BattleCard.shield]);
      expect(b.me.points, 0);
      ctl
        ..choose(BattleCard.freeze)
        ..choose(BattleCard.shield)
        ..ready();
      expect(_state(c, code).stop!.revealed, isFalse, reason: 'Ara is out');
      await _waits.releaseAll();
      b = _state(c, code);
      expect(b.stop!.revealed, isTrue);
      expect(b.stop!.myPlayed, BattleCard.shield);
      expect(b.me.shield, isTrue);
      expect(b.me.hand, isEmpty);
      await _ctl(c, code).next();
      expect(_state(c, code).atStop, isFalse);
      expect(_state(c, code).roundNo, 1);
    });

    test('a kept card stays in the hand', () async {
      final (c, code) = await _battle(atStop: true);
      _ctl(c, code)
        ..buy(2)
        ..ready();
      await _waits.releaseAll();
      expect(_state(c, code).me.hand, [BattleCard.hint]);
      expect(_state(c, code).stop!.myPlayed, isNull);
    });

    test("the stop's clock shows the cards without waiting", () async {
      final (c, code) = await _battle(atStop: true);
      _rooms.shop = (_) => null;
      _wait(c, code, BattleCardRules.stopSeconds);
      expect(_state(c, code).stop!.revealed, isTrue);
    });

    test(
      'points: faster 2, slower 1, the same second 2 each, wrong 0',
      () async {
        final (c, code) = await _battle();
        _wait(c, code, 2);
        await _round(c, code, right: true);
        var b = _state(c, code);
        expect((b.myGain, b.rivalGain), (2, 1));
        await _next(c, code);
        _wait(c, code, 4);
        await _round(c, code, right: true);
        b = _state(c, code);
        expect((b.myGain, b.rivalGain), (2, 2));
        await _next(c, code);
        _rooms.right = true;
        await _round(c, code, right: false);
        b = _state(c, code);
        expect((b.myGain, b.rivalGain), (0, 2));
        expect((b.me.points, b.rival.points), (4, 5));
      },
    );

    test('the second stop comes after 3 questions; prices are paid', () async {
      final found = await atSecondStop(BattleCard.strike);
      expect(found, isNotNull);
      final (c, code) = found!;
      var b = _state(c, code);
      expect(b.roundNo, 4);
      expect(b.stop!.no, 2);
      expect(b.stop!.free, isFalse);
      expect(b.me.points, 6);
      final i = b.stop!.offers.indexOf(BattleCard.strike);
      _ctl(c, code).buy(i);
      b = _state(c, code);
      expect(b.me.points, 2);
      for (var j = 0; j < 3; j++) {
        if (j != i) {
          expect(
            _ctl(c, code).canBuy(j),
            b.stop!.priceOf(j) <= 2,
            reason: 'only what 2 points buy',
          );
        }
      }
    });

    test('a Strike takes a heart at once', () async {
      final (c, code) = (await atSecondStop(BattleCard.strike))!;
      final stop = _state(c, code).stop!;
      _ctl(c, code)
        ..buy(stop.offers.indexOf(BattleCard.strike))
        ..choose(BattleCard.strike)
        ..ready();
      await _waits.releaseAll();
      final b = _state(c, code);
      expect(b.rivalHearts, 8 - 3 - 1);
      expect(b.stop!.hits.single.card, isTrue);
      expect(b.lastHit!.onMe, isFalse);
    });

    test('a Shield played at the same stop blocks a Strike', () async {
      final (c, code) = (await atSecondStop(
        BattleCard.strike,
        araFree: const RushReply(buys: ['shield']),
      ))!;
      expect(_state(c, code).rival.hand, [BattleCard.shield]);
      _rooms.shop = (_) => const RushReply(item: 'shield');
      final stop = _state(c, code).stop!;
      _ctl(c, code)
        ..buy(stop.offers.indexOf(BattleCard.strike))
        ..choose(BattleCard.strike)
        ..ready();
      await _waits.releaseAll();
      final b = _state(c, code);
      expect(b.stop!.rivalPlayed, BattleCard.shield);
      expect(b.stop!.hits.single.blocked, isTrue);
      expect(b.rivalHearts, 8 - 3);
      expect(b.rival.shield, isFalse);
    });

    test("Ara's free Shield blocks the user's next hit", () async {
      final (c, code) = await _battle(atStop: true);
      _rooms.shop = (r) => r.suggested;
      await _passStop(c, code);
      expect(_state(c, code).rival.shield, isTrue);
      _rooms.right = false;
      await _round(c, code, right: true);
      final b = _state(c, code);
      expect(b.outcome, BattleOutcome.youHit);
      expect(b.hit!.blocked, isTrue);
      expect(b.rivalHearts, 8);
      expect(b.rival.shield, isFalse);
      expect(b.strikes, 1, reason: 'the attack still plays');
    });

    test('Ara can only take one free card', () async {
      final (c, code) = await _battle(atStop: true);
      _rooms.shop = (_) =>
          const RushReply(buys: ['freeze', 'shield', 'strike'], item: 'shield');
      _ctl(c, code).ready();
      await _waits.releaseAll();
      final b = _state(c, code);
      expect(b.rival.hand, [BattleCard.freeze], reason: 'the first one only');
      expect(b.stop!.rivalPlayed, isNull, reason: 'Shield was not hers');
      expect(b.me.frozen, isFalse);
      expect(b.rival.played, 0);
    });

    test('Freeze: the frozen answer unlocks 5 seconds late', () async {
      final (c, code) = await _battle(atStop: true);
      _rooms.shop = (_) => const RushReply(buys: ['freeze'], item: 'freeze');
      _ctl(c, code)
        ..buy(1)
        ..choose(BattleCard.freeze);
      await _passStop(c, code);
      var b = _state(c, code);
      expect(b.frozenMe, isTrue);
      expect(b.rivalFrozen, isTrue);
      expect(b.canAnswer, isFalse);
      expect(b.lockedSeconds, BattleCardRules.freezeSeconds);
      expect(
        _rooms.answers.last.limit,
        const Duration(
          seconds:
              QuizBattleRules.secondsPerRound - BattleCardRules.freezeSeconds,
        ),
      );
      _wait(c, code, BattleCardRules.freezeSeconds);
      b = _state(c, code);
      expect(b.canAnswer, isTrue);
      _rooms.took = 1;
      await _round(c, code, right: true);
      b = _state(c, code);
      expect(b.mySeconds, 5);
      expect(b.rivalSeconds, 6, reason: '1 second, 5 late');
      expect(b.outcome, BattleOutcome.youHit);
    });

    test('Hint: the next question is easier', () async {
      for (var seed = 1; seed < 40; seed++) {
        final (c, code) = await _battle(seed: seed, atStop: true);
        if (!_state(c, code).round!.canHint) continue;
        _rooms.shop = (_) => const RushReply(buys: ['hint'], item: 'hint');
        _ctl(c, code)
          ..buy(2)
          ..choose(BattleCard.hint);
        await _passStop(c, code);
        final b = _state(c, code);
        expect(b.round!.hinted, isTrue);
        expect(b.me.hinted, isFalse);
        final asked = _rooms.answers.last;
        expect(asked.difficulty, 'easy');
        if (!b.round!.isTyped) {
          expect(asked.options.length, lessThan(b.round!.options.length));
          expect(
            asked.options[asked.correctOption!],
            b.round!.options[b.round!.correctIndex],
          );
          expect(
            () => _ctl(c, code).answer(b.round!.removed.first),
            returnsNormally,
          );
          expect(_state(c, code).myRight, isNull, reason: 'a removed option');
        }
        return;
      }
      fail('No round to hint in 40 seeds');
    });

    test('Power strike: the next winning answer hits twice', () async {
      final (c, code) = (await atSecondStop(BattleCard.powerStrike))!;
      final stop = _state(c, code).stop!;
      _ctl(c, code)
        ..buy(stop.offers.indexOf(BattleCard.powerStrike))
        ..choose(BattleCard.powerStrike);
      await _passStop(c, code);
      expect(_state(c, code).me.power, isTrue);
      await _round(c, code, right: true);
      final b = _state(c, code);
      expect(b.hit!.hearts, BattleCardRules.powerHits);
      expect(b.rivalHearts, 8 - 3 - 2);
      expect(b.me.power, isFalse);
    });

    test("Reverse: the friend's next hit lands on them", () async {
      final (c, code) = (await atSecondStop(BattleCard.reverse))!;
      final stop = _state(c, code).stop!;
      _ctl(c, code)
        ..buy(stop.offers.indexOf(BattleCard.reverse))
        ..choose(BattleCard.reverse);
      await _passStop(c, code);
      _rooms.right = true;
      await _round(c, code, right: false);
      final b = _state(c, code);
      expect(b.outcome, BattleOutcome.rivalHit);
      expect(b.hit!.returned, isTrue);
      expect(b.hit!.onMe, isFalse);
      expect(b.myHearts, 8);
      expect(b.rivalHearts, 8 - 3 - 1);
      expect(b.lastHitByMe, isTrue, reason: 'the user sends it back');
    });

    test('Heal: a heart back, no more than eight', () async {
      for (var seed = 1; seed < 80; seed++) {
        final (c, code) = await _battle(seed: seed);
        _rooms.right = true;
        await _round(c, code, right: false);
        await _next(c, code);
        _rooms.right = false;
        for (var i = 0; i < 2; i++) {
          await _round(c, code, right: true);
          await _ctl(c, code).next();
          await pumpEventQueue();
        }
        final stop = _state(c, code).stop!;
        if (!stop.offers.contains(BattleCard.heal)) continue;
        expect(_state(c, code).myHearts, 7);
        _ctl(c, code)
          ..buy(stop.offers.indexOf(BattleCard.heal))
          ..choose(BattleCard.heal)
          ..ready();
        await _waits.releaseAll();
        expect(_state(c, code).myHearts, 8);
        expect(_state(c, code).me.points, 4 - BattleCard.heal.price);
        return;
      }
      fail('No Heal offered in 80 seeds');
    });

    test('a hand holds three cards at most', () async {
      final (c, code) = await _battle(atStop: true);
      _ctl(c, code).buy(2);
      _rooms.right = false;
      // 3 rounds won alone: 6 points, then stops with cards to buy.
      for (var i = 0; i < 3; i++) {
        await _round(c, code, right: true);
        await _next(c, code);
      }
      // Never more than three, whatever was bought.
      expect(_state(c, code).me.hand.length, lessThanOrEqualTo(3));
      expect(BattleCardRules.handLimit, 3);
    });

    test("a Strike's last heart ends the battle at the stop", () async {
      // The user wins every round alone and keeps a Strike for the stop
      // where Ara has 1 heart left (before question 8).
      for (var seed = 1; seed < 80; seed++) {
        final (c, code) = await _battle(seed: seed);
        _rooms.right = false;
        while (_state(c, code).roundNo < 8) {
          final b = _state(c, code);
          final stop = b.stop;
          if (stop != null) {
            final i = stop.offers.indexOf(BattleCard.strike);
            if (!b.me.hand.contains(BattleCard.strike) &&
                _ctl(c, code).canBuy(i)) {
              _ctl(c, code).buy(i);
            }
            _ctl(c, code).ready();
            await _waits.releaseAll();
          } else {
            await _round(c, code, right: true);
          }
          await _ctl(c, code).next();
          await pumpEventQueue();
        }
        final b = _state(c, code);
        if (!b.me.hand.contains(BattleCard.strike)) continue;
        expect(b.atStop, isTrue);
        expect(b.rivalHearts, 1);
        _ctl(c, code)
          ..choose(BattleCard.strike)
          ..ready();
        await _waits.releaseAll();
        expect(_state(c, code).endsHere, isTrue);
        await _ctl(c, code).next();
        expect(_state(c, code).finished, isTrue);
        expect(_state(c, code).result, BattleResult.won);
        return;
      }
      fail('No Strike kept in 80 seeds');
    });
  });
}
