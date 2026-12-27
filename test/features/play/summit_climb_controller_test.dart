import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Summit Climb rules (D-49): climbing, slips and pulls, the rope, the
/// storm, camps and gear, the team's help, and the payout.

const _quiz = 'intro-computing';
final _provider = summitClimbControllerProvider(_quiz);

/// Dice the test controls. [roll] answers every chance (by default the
/// classmates are wrong and nobody slips); [below] takes [picks] first,
/// then n - 1, which leaves the deck in order and makes both classmates
/// vote Tent.
final class _Dice implements SummitDice {
  bool Function(double p) roll = (_) => false;
  final picks = <int>[];

  @override
  bool chance(double p) => roll(p);

  @override
  int below(int n) => picks.isNotEmpty ? picks.removeAt(0) : n - 1;
}

late _Dice _dice;

Future<ProviderContainer> _start({
  FakeConfig config = FakeConfig.instant,
}) async {
  _dice = _Dice();
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      summitDiceProvider.overrideWithValue(_dice),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  container.listen(_provider, (_, _) {});
  await container.read(_provider.future);
  return container;
}

SummitClimbState _climb(ProviderContainer c) => c.read(_provider).requireValue;
SummitClimbController _ctl(ProviderContainer c) => c.read(_provider.notifier);

int _wrongOf(SummitClimbState s) {
  final q = s.question;
  return [
    for (var i = 0; i < q.options.length; i++)
      if (i != q.correctIndex && !s.hidden.contains(i)) i,
  ].first;
}

Future<void> _play(ProviderContainer c, {required bool right}) async {
  final s = _climb(c);
  _ctl(c).answer(right ? s.question.correctIndex : _wrongOf(s));
  await _ctl(c).next();
}

/// Plays right answers to the next camp.
Future<void> _toCamp(ProviderContainer c) async {
  while (_climb(c).phase == SummitPhase.question) {
    await _play(c, right: true);
  }
}

void main() {
  test('a climb starts at Base with a full rope and the storm below', () async {
    final c = await _start();
    final s = _climb(c);
    expect(s.deck, hasLength(sampleIntroComputingQuestions.length));
    expect(s.question.id, sampleIntroComputingQuestions.first.id);
    expect(s.step, 0);
    expect(s.rope, SummitClimbRules.rope);
    expect(s.phase, SummitPhase.question);
    expect(s.ask, SummitAsk.climb);
    expect(s.secondsLeft, SummitClimbRules.secondsPerQuestion);
    expect(s.storm, closeTo(-3 + 0.35, 1e-9));
    expect(s.stormQuestions, 6);
    expect(s.slip, isNull);
  });

  test('a right answer climbs one switchback', () async {
    final c = await _start();
    await _play(c, right: true);
    final s = _climb(c);
    expect(s.step, 1);
    expect(s.news, SummitNews.climbed);
    expect(s.right, 1);
    expect(s.asked, 1);
    expect(s.drawn, 2);
  });

  test('a wrong answer slips you; a right pull puts you back', () async {
    final c = await _start();
    await _play(c, right: false);
    var s = _climb(c);
    expect(s.step, 0);
    expect(s.slip?.isYou, isTrue);
    expect(s.ask, SummitAsk.pull);
    expect(s.secondsLeft, SummitClimbRules.pullSeconds);
    expect(s.news, SummitNews.youSlipped);
    expect(s.missed, hasLength(1));

    await _play(c, right: true);
    s = _climb(c);
    expect(s.slip, isNull);
    expect(s.rope, SummitClimbRules.rope);
    expect(s.news, SummitNews.pulledUp);
    expect(s.ask, SummitAsk.climb);
  });

  test('a missed pull frays the rope', () async {
    final c = await _start();
    await _play(c, right: false);
    await _play(c, right: false);
    final s = _climb(c);
    expect(s.slip, isNull);
    expect(s.rope, SummitClimbRules.rope - 1);
    expect(s.news, SummitNews.ropeFrayed);
    expect(s.missed, hasLength(2));
  });

  test('the clock running out counts as a slip', () async {
    final c = await _start();
    for (var i = 0; i < SummitClimbRules.secondsPerQuestion; i++) {
      _ctl(c).tick();
    }
    var s = _climb(c);
    expect(s.timedOut, isTrue);
    expect(s.secondsLeft, 0);
    expect(s.missed.single.given, isNull);
    await _ctl(c).next();
    s = _climb(c);
    expect(s.slip?.isYou, isTrue);
  });

  test(
    'a classmate who misses may slip; your right pull rescues them',
    () async {
      final c = await _start();
      // Mika right, Jun wrong, and Jun slips.
      _dice.roll = (p) =>
          p == SummitMate.mika.accuracy || p == SummitClimbRules.mateSlipChance;
      await _play(c, right: true);
      var s = _climb(c);
      expect(s.slip?.id, 'jun');
      expect(s.news, SummitNews.mateSlipped);
      expect(s.newsWho, 'jun');
      expect(s.ask, SummitAsk.pull);

      await _play(c, right: true);
      s = _climb(c);
      expect(s.slip, isNull);
      expect(s.rescues, 1);
      expect(s.newsWho, SummitClimbState.you);
      expect(s.newsAbout, 'jun');
      expect(s.rope, SummitClimbRules.rope);
    },
  );

  test('a classmate on the path can pull when you miss', () async {
    final c = await _start();
    _dice.roll = (p) =>
        p == SummitMate.mika.accuracy || p == SummitClimbRules.mateSlipChance;
    await _play(c, right: true);
    await _play(c, right: false);
    final s = _climb(c);
    expect(s.slip, isNull);
    expect(s.rope, SummitClimbRules.rope);
    expect(s.rescues, 0);
    expect(s.mateRescues['mika'], 1);
    expect(s.newsWho, 'mika');
  });

  test('nobody pulls: the rope frays, and one slip a leg', () async {
    final c = await _start();
    _dice.roll = (p) => p == SummitClimbRules.mateSlipChance;
    await _play(c, right: true);
    expect(_climb(c).slip?.id, 'jun');
    await _play(c, right: false);
    var s = _climb(c);
    expect(s.rope, SummitClimbRules.rope - 1);
    expect(s.slip, isNull);
    // The same leg: no second slip.
    await _play(c, right: true);
    s = _climb(c);
    expect(s.slip, isNull);
    expect(s.step, 2);
  });

  test('the second switchback is a rope clue, shared out in turn', () async {
    final c = await _start();
    await _play(c, right: true);
    var s = _climb(c);
    expect(s.ask, SummitAsk.clue);
    expect(s.clues, hasLength(3));
    expect(s.clues.map((c) => c.$1), [SummitClimbState.you, 'mika', 'jun']);
    expect(s.clues.map((c) => c.$2), isNot(contains(s.question.correctIndex)));
    expect(s.sharedClues, hasLength(2));
    for (var i = 0; i < SummitClimbRules.lateClueSeconds; i++) {
      _ctl(c).tick();
    }
    s = _climb(c);
    expect(s.sharedClues, hasLength(3));
  });

  test('asking the team works once a leg', () async {
    final c = await _start();
    _dice.roll = (p) => p == SummitMate.mika.accuracy;
    expect(_climb(c).canAsk, isTrue);
    _ctl(c).askTeam();
    var s = _climb(c);
    expect(s.suggestion?.$1, 'mika');
    expect(s.suggestion?.$2, s.question.correctIndex);
    expect(s.canAsk, isFalse);
    await _play(c, right: true);
    await _play(c, right: true);
    s = _climb(c);
    expect(s.suggestion, isNull);
    expect(s.canAsk, isFalse, reason: 'still the first leg');
  });

  test('a wrong suggestion points at a wrong answer', () async {
    final c = await _start();
    _ctl(c).askTeam();
    final s = _climb(c);
    expect(s.suggestion?.$2, isNot(s.question.correctIndex));
  });

  test('a camp mends the rope, holds the storm and votes for gear', () async {
    final c = await _start();
    await _play(c, right: false);
    await _play(c, right: false); // Rope 5.
    final stormBefore = _climb(c).storm;
    await _toCamp(c);
    var s = _climb(c);
    expect(s.phase, SummitPhase.camp);
    expect(s.step, 3);
    expect(s.leg, 1);
    expect(s.rope, SummitClimbRules.rope);
    // Three more questions climbed the storm, the camp pushed it back two.
    expect(s.storm, closeTo(stormBefore + 0.35 * (3 - 1 - 2), 1e-9));
    expect(s.votes, {'mika': SummitGear.tent, 'jun': SummitGear.tent});

    // Two votes for the Tent beat yours.
    final storm = s.storm;
    _ctl(c).vote(SummitGear.rope);
    s = _climb(c);
    expect(s.gear, SummitGear.tent);
    expect(s.votes[SummitClimbState.you], SummitGear.rope);
    expect(s.storm, closeTo(storm - 0.35 * 3, 1e-9));
    _ctl(c).vote(SummitGear.lantern);
    expect(_climb(c).gear, SummitGear.tent, reason: 'one vote a camp');

    _ctl(c).leaveCamp();
    s = _climb(c);
    expect(s.phase, SummitPhase.question);
    expect(s.news, SummitNews.none);
    expect(s.canAsk, isTrue, reason: 'a new leg');
  });

  test('a three-way split goes your way; the Lantern hides two', () async {
    final c = await _start();
    await _play(c, right: true);
    await _play(c, right: true);
    // The camp's votes: Mika the Rope, Jun the Lantern.
    _dice.picks.addAll([0, 1]);
    await _play(c, right: true);
    var s = _climb(c);
    expect(s.votes, {'mika': SummitGear.rope, 'jun': SummitGear.lantern});
    _ctl(c).vote(SummitGear.tent);
    expect(_climb(c).gear, SummitGear.tent);

    // Again: this time your vote makes two for the Lantern.
    _ctl(c).restart();
    await c.read(_provider.future);
    await _play(c, right: true);
    await _play(c, right: true);
    _dice.picks.addAll([0, 1]);
    await _play(c, right: true);
    _ctl(c).vote(SummitGear.lantern);
    expect(_climb(c).gear, SummitGear.lantern);
    _ctl(c).leaveCamp();
    s = _climb(c);
    // Question 4 is true or false: the Lantern waits for question 5.
    expect(s.question.options, hasLength(2));
    expect(s.hidden, isEmpty);
    expect(s.lantern, isTrue);
    await _play(c, right: true);
    s = _climb(c);
    expect(s.hidden, hasLength(SummitClimbRules.lanternHides));
    expect(s.hidden, isNot(contains(s.question.correctIndex)));
    expect(s.lantern, isFalse, reason: 'one question only');
    await _play(c, right: true);
    expect(_climb(c).hidden, isEmpty);
  });

  test('a quick team cannot leave the storm far behind', () async {
    final c = await _start();
    var guard = 0;
    while (_climb(c).step < 8 && guard++ < 30) {
      if (_climb(c).phase == SummitPhase.camp) {
        _ctl(c)
          ..vote(SummitGear.rope)
          ..leaveCamp();
      } else {
        await _play(c, right: true);
      }
    }
    final s = _climb(c);
    expect(
      s.storm,
      closeTo(
        s.step -
            SummitClimbRules.ropeSpan -
            SummitClimbRules.stormMaxLag +
            SummitClimbRules.stormPerQuestion,
        1e-9,
      ),
    );
    expect(s.stormQuestions, 8);
  });

  test('the storm catches a team that keeps slipping', () async {
    final c = await _start();
    var guard = 0;
    while (!_climb(c).finished && guard++ < 50) {
      await _play(c, right: false);
    }
    final s = _climb(c);
    expect(s.phase, SummitPhase.stormed);
    expect(s.won, isFalse);
    expect(s.studyPoints, 0);
  });

  test('the rope snaps after too many missed pulls', () async {
    final c = await _start();
    var guard = 0;
    while (!_climb(c).finished && guard++ < 200) {
      final s = _climb(c);
      if (s.phase == SummitPhase.camp) {
        _ctl(c).vote(SummitGear.tent);
        _ctl(c).leaveCamp();
        continue;
      }
      // Miss every pull; climb only when the storm is close.
      final close = s.stormQuestions <= 3;
      await _play(c, right: s.ask != SummitAsk.pull && close);
    }
    final s = _climb(c);
    expect(s.phase, SummitPhase.snapped);
    expect(s.rope, 0);
    expect(s.saved, isTrue);
  });

  test('the summit pays study points and banks the misses', () async {
    final c = await _start();
    final before = await c.read(walletRepositoryProvider).fetchWallet();
    await _play(c, right: false);
    await _play(c, right: true);
    var guard = 0;
    while (!_climb(c).finished && guard++ < 50) {
      if (_climb(c).phase == SummitPhase.camp) {
        _ctl(c).vote(SummitGear.tent);
        _ctl(c).leaveCamp();
      } else {
        await _play(c, right: true);
      }
    }
    final s = _climb(c);
    expect(s.phase, SummitPhase.summit);
    expect(s.won, isTrue);
    expect(s.step, SummitClimbRules.steps);
    expect(s.height, 4);
    expect(s.studyPoints, 12 * 5 + 40);
    expect(s.xp, (12 * 5 + 40) * 10);
    expect(s.asked, 14);
    expect(s.right, 13);
    expect(s.saved, isTrue);
    final after = await c.read(walletRepositoryProvider).fetchWallet();
    expect(after.studyPoints, before.studyPoints + 100);
    expect(after.xp, before.xp + 1000);
    expect(after.talons, before.talons, reason: 'games never pay talons');

    final bank = await c.read(mistakeRepositoryProvider).fetchMistakes();
    expect(
      bank.map((e) => e.questionId),
      contains(sampleIntroComputingQuestions.first.id),
    );
  });

  test('a hidden or second answer changes nothing', () async {
    final c = await _start();
    final q = _climb(c).question;
    _ctl(c).answer(q.correctIndex);
    _ctl(c).answer(_wrongOf(_climb(c)));
    expect(_climb(c).right, 1);
    expect(_climb(c).missed, isEmpty);
  });

  test('restart climbs again from Base', () async {
    final c = await _start();
    await _play(c, right: true);
    _ctl(c).restart();
    final s = await c.read(_provider.future);
    expect(s.step, 0);
    expect(s.asked, 0);
  });

  test('the empty scenario has nothing to climb', () async {
    final c = await _start(
      config: const FakeConfig(scenario: FakeScenario.empty),
    );
    expect(_climb(c).deck, isEmpty);
    _ctl(c).tick();
    _ctl(c).answer(0);
    await _ctl(c).next();
    expect(_climb(c).asked, 0);
  });
}
