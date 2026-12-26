import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// The Boss Fight adventure (D-31, D-32): a path of enemies to the boss,
/// hearts by quiz size, camp, spells charged by right answers, and the
/// enemies' spells shown a round ahead.

const _quiz = sampleQuizId;
final _provider = bossFightControllerProvider((
  quizId: _quiz,
  level: BossFightLevel.normal,
));

Future<ProviderContainer> _open({
  FakeConfig config = FakeConfig.instant,
  int seed = 7,
  List<Override> overrides = const [],
}) async {
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      bossFightRandomProvider.overrideWithValue(Random(seed)),
      ...overrides,
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  container.listen(_provider, (_, _) {});
  try {
    await container.read(_provider.future);
  } on RepositoryException {
    // The error scenario: the test reads the state itself.
  }
  return container;
}

/// The map, then the first fight.
Future<ProviderContainer> _start({
  int seed = 7,
  List<Override> overrides = const [],
}) async {
  final c = await _open(seed: seed, overrides: overrides);
  _ctl(c).start();
  return c;
}

BossFightState _fight(ProviderContainer c) => c.read(_provider).requireValue;
BossFightController _ctl(ProviderContainer c) => c.read(_provider.notifier);

/// Answers the round on screen right or wrong.
void _answer(ProviderContainer c, {required bool right}) {
  final round = _fight(c).round!;
  if (round.isTyped) {
    _ctl(c).type(right ? round.answer : '${round.answer} nope');
    _ctl(c).submit();
  } else if (right) {
    _ctl(c).answer(round.correctIndex);
  } else {
    final wrong = [
      for (var i = 0; i < round.options.length; i++)
        if (i != round.correctIndex && !round.removed.contains(i)) i,
    ].first;
    _ctl(c).answer(wrong);
  }
}

/// Answers and moves on.
void _play(ProviderContainer c, {required bool right}) {
  _answer(c, right: right);
  _ctl(c).next();
}

/// Right answers until the enemy in progress is down: camp, or won.
void _clear(ProviderContainer c) {
  final stage = _fight(c).stage;
  while (_fight(c).phase == BossFightPhase.answering &&
      _fight(c).stage == stage) {
    _play(c, right: true);
  }
}

/// Clears every enemy before the boss, resting at each camp.
void _toBoss(ProviderContainer c) {
  while (!_fight(c).current.isBoss) {
    _clear(c);
    _ctl(c).rest();
  }
}

/// A wallet that cannot add anything.
class _BrokenWallet extends FakeWalletRepository {
  _BrokenWallet() : super(FakeConfig.instant);

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) async => throw const RepositoryException('earn failed');
}

Future<Wallet> _wallet(ProviderContainer c) =>
    c.read(walletRepositoryProvider).fetchWallet();

void main() {
  test('the level sets the enemies\' hearts (D-37)', () async {
    final container = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    Future<int> hearts(BossFightLevel level) async {
      final provider = bossFightControllerProvider((
        quizId: _quiz,
        level: level,
      ));
      container.listen(provider, (_, _) {});
      final fight = await container.read(provider.future);
      return fight.stages.fold<int>(0, (sum, s) => sum + s.hearts);
    }

    expect(await hearts(BossFightLevel.easy), 12);
    expect(await hearts(BossFightLevel.normal), 20);
    expect(await hearts(BossFightLevel.hard), 30);
    expect(await container.read(bossFightHeartsProvider(_quiz).future), {
      BossFightLevel.easy: 12,
      BossFightLevel.normal: 20,
      BossFightLevel.hard: 30,
    });
  });

  group('the map', () {
    test('an adventure opens on the map, nothing asked yet', () async {
      final c = await _open();
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.ready);
      expect(fight.round, isNull);
      expect(fight.questions, hasLength(sampleIntroComputingQuestions.length));
      expect(fight.playerHearts, BossFightRules.playerHearts);
      expect(fight.known, PlayerSpell.starting);
      expect(fight.charge, 0);
      expect(fight.canAnswer, isFalse);
    });

    test('the enemies’ hearts follow the quiz size', () async {
      final c = await _open();
      final stages = _fight(c).stages;
      // 20 questions: 20 hearts in all, the boss the most.
      expect(
        [for (final s in stages) s.enemy],
        [
          BossFightEnemy.fibSprite,
          BossFightEnemy.muddleImp,
          BossFightEnemy.blankGolem,
          BossFightEnemy.examWarden,
        ],
      );
      expect([for (final s in stages) s.hearts], [3, 4, 5, 8]);
    });

    test('start opens the first fight in its type', () async {
      final c = await _start();
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.answering);
      expect(fight.stage, 0);
      expect(fight.enemy, BossFightEnemy.fibSprite);
      expect(fight.enemyHearts, 3);
      expect(fight.round!.mode, QuestionType.trueOrFalse);
      expect(fight.turn, 0);
      expect(fight.effect, isNull);

      _ctl(c).start();
      expect(_fight(c).turn, 0, reason: 'start only works on the map');
    });
  });

  group('fighting', () {
    test('a right answer hits the enemy and charges spells', () async {
      final c = await _start();
      _answer(c, right: true);
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.playerHit);
      expect(fight.enemyHearts, 2);
      expect(fight.playerHearts, BossFightRules.playerHearts);
      expect(fight.charge, BossFightRules.tapCharge);
      expect(fight.rights, 1);
      expect(fight.strikes, 1);
      expect(fight.outcome!.right, isTrue);
      expect(fight.outcome!.damage, 1);
      expect(fight.outcome!.switchedTo, isNull, reason: 'enemies keep type');
      _ctl(c).next();
      expect(_fight(c).round!.mode, QuestionType.trueOrFalse);
      expect(_fight(c).turn, 1);
    });

    test('a wrong answer lets the enemy hit back', () async {
      final c = await _start();
      final before = _fight(c).round!;
      _answer(c, right: false);
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.enemyHit);
      expect(fight.playerHearts, BossFightRules.playerHearts - 1);
      expect(fight.enemyHearts, 3);
      expect(fight.charge, 0);
      expect(fight.missed.single.round, same(before));
      expect(fight.outcome!.taken, 1);
      expect(fight.weakSpots, [fight.questions.indexOf(before.question)]);
    });

    test('an answered round ignores more answers', () async {
      final c = await _start();
      _answer(c, right: true);
      _ctl(c).answer(0);
      _ctl(c).type('x');
      _ctl(c).submit();
      expect(_fight(c).enemyHearts, 2);
      expect(_fight(c).strikes, 1);
    });

    test('a typed round waits for an answer, then checks it', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).rest();
      _clear(c);
      _ctl(c).rest();
      // Blank Golem asks in fill in the blanks.
      final round = _fight(c).round!;
      expect(round.mode, QuestionType.fillInTheBlanks);
      expect(_fight(c).canSubmit, isFalse);
      _ctl(c).submit();
      expect(_fight(c).phase, BossFightPhase.answering);
      _ctl(c).type('  ${round.answer.toUpperCase()} ');
      expect(_fight(c).canSubmit, isTrue);
      final charge = _fight(c).charge;
      _ctl(c).submit();
      expect(_fight(c).phase, BossFightPhase.playerHit);
      expect(
        _fight(c).charge,
        min(BossFightRules.maxCharge, charge + BossFightRules.typedCharge),
      );
    });

    test('charge stops at its most', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).rest();
      _clear(c);
      expect(_fight(c).charge, BossFightRules.maxCharge);
    });

    test('hearts run out: the adventure is lost', () async {
      final c = await _start();
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        expect(_fight(c).phase, BossFightPhase.answering);
        _play(c, right: false);
      }
      expect(_fight(c).phase, BossFightPhase.lost);
      expect(_fight(c).finished, isTrue);
      expect(_fight(c).defeated, 0);
    });

    test('a miss keeps what the player answered', () async {
      final c = await _start();
      final picked = _fight(c).round!;
      _answer(c, right: false);
      final tapped = _fight(c).picked!;
      expect(_fight(c).missed.single.round, picked);
      expect(_fight(c).missed.single.given, picked.options[tapped]);
      _ctl(c).next();
      _clear(c);
      _ctl(c).rest();
      _clear(c);
      _ctl(c).rest();
      final typed = _fight(c).round!;
      expect(typed.isTyped, isTrue);
      _ctl(c).type('  cpu unit ');
      _ctl(c).submit();
      expect(_fight(c).missed.last.round, typed);
      expect(_fight(c).missed.last.given, 'cpu unit');
    });
  });

  group('camp', () {
    test('an enemy down leads to camp: a heart back, two spells', () async {
      final c = await _start();
      _play(c, right: false);
      _clear(c);
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.camp);
      expect(fight.stage, 0);
      expect(fight.defeated, 1);
      expect(fight.playerHearts, BossFightRules.playerHearts);
      expect(fight.healed, 1);
      expect(fight.offers, [PlayerSpell.heal, PlayerSpell.powerStrike]);
    });

    test('learning a spell goes on to the next enemy', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.anchor);
      expect(_fight(c).phase, BossFightPhase.camp, reason: 'not offered');
      _ctl(c).learn(PlayerSpell.powerStrike);
      final fight = _fight(c);
      expect(fight.known, [...PlayerSpell.starting, PlayerSpell.powerStrike]);
      expect(fight.stage, 1);
      expect(fight.enemy, BossFightEnemy.muddleImp);
      expect(fight.enemyHearts, 4);
      expect(fight.round!.mode, QuestionType.multipleChoice);
      expect(fight.turn, 0);
    });

    test('the spell learned is fresh until cast or the next camp', () async {
      final c = await _start();
      expect(_fight(c).fresh, isNull);
      _clear(c);
      _ctl(c).learn(PlayerSpell.powerStrike);
      expect(_fight(c).fresh, PlayerSpell.powerStrike);
      // Answers keep it fresh until it is cast.
      while (!_fight(c).canCast(PlayerSpell.powerStrike)) {
        _play(c, right: true);
        expect(_fight(c).stage, 1);
        expect(_fight(c).fresh, PlayerSpell.powerStrike);
      }
      _ctl(c).cast(PlayerSpell.powerStrike);
      expect(_fight(c).powerStrike, isTrue);
      expect(_fight(c).fresh, isNull);
    });

    test('the next camp ends the fresh spell; resting learns none', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.heal);
      expect(_fight(c).fresh, PlayerSpell.heal);
      _clear(c);
      expect(_fight(c).phase, BossFightPhase.camp);
      expect(_fight(c).fresh, isNull);
      _ctl(c).rest();
      expect(_fight(c).fresh, isNull);
    });

    test('the next camp offers what is left, Anchor last', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.heal);
      _clear(c);
      expect(_fight(c).offers, [PlayerSpell.powerStrike, PlayerSpell.anchor]);
    });

    test('resting gives another heart instead', () async {
      final c = await _start();
      _play(c, right: false);
      _play(c, right: false);
      _clear(c);
      expect(_fight(c).playerHearts, BossFightRules.playerHearts - 1);
      _ctl(c).rest();
      expect(_fight(c).playerHearts, BossFightRules.playerHearts);
      expect(_fight(c).known, PlayerSpell.starting);
      expect(_fight(c).stage, 1);
    });

    test('camp ignores fighting, fighting ignores camp', () async {
      final c = await _start();
      _ctl(c).rest();
      _ctl(c).learn(PlayerSpell.heal);
      expect(_fight(c).stage, 0);
      _clear(c);
      _ctl(c).answer(0);
      _ctl(c).next();
      expect(_fight(c).phase, BossFightPhase.camp);
    });
  });

  group('the boss', () {
    test('missed questions come back first', () async {
      final c = await _start();
      final rounds = BossFightRounds(_fight(c).questions);
      bool typeable(int i) => rounds
          .modesOf(_fight(c).questions[i])
          .contains(QuestionType.identification);
      // Miss until a missed question can come back in identification.
      final missed = <int>[];
      while (!missed.any(typeable)) {
        missed.add(_fight(c).questions.indexOf(_fight(c).round!.question));
        _play(c, right: false);
      }
      _toBoss(c);
      final fight = _fight(c);
      expect(fight.enemy, BossFightEnemy.examWarden);
      expect(fight.enemyHearts, 8);
      final first = fight.questions.indexOf(fight.round!.question);
      expect(first, missed.firstWhere(typeable));
      expect(fight.weakSpots, isNot(contains(first)));
    });

    test('it starts in identification and switches after a hit', () async {
      final c = await _start();
      _toBoss(c);
      expect(_fight(c).round!.mode, QuestionType.identification);
      _answer(c, right: true);
      final switched = _fight(c).outcome!.switchedTo;
      expect(switched, isNotNull);
      expect(switched, isNot(QuestionType.identification));
      expect(_fight(c).mode, switched);
    });

    test('a miss keeps the type', () async {
      final c = await _start();
      _toBoss(c);
      _answer(c, right: false);
      expect(_fight(c).mode, QuestionType.identification);
      expect(_fight(c).outcome!.switchedTo, isNull);
    });

    test('the boss down wins the adventure', () async {
      final c = await _start();
      _toBoss(c);
      _clear(c);
      expect(_fight(c).phase, BossFightPhase.won);
      expect(_fight(c).defeated, 4);
      // 20 hearts, plus a right answer for each Armor (Fib Sprite's third
      // round, the boss's sixth): more rounds than the quiz has questions.
      expect(_fight(c).rights, 22);
      expect(_fight(c).missed, isEmpty);
    });

    test('restart goes back to the map', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.heal);
      _ctl(c).restart();
      await c.read(_provider.future);
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.ready);
      expect(fight.known, PlayerSpell.starting);
      expect(fight.strikes, 0);
      expect(fight.charge, 0);
    });
  });

  group('player spells', () {
    test('spells need charge, and to be known', () async {
      final c = await _start();
      expect(_fight(c).canCast(PlayerSpell.shield), isFalse);
      _play(c, right: true);
      _play(c, right: true);
      expect(_fight(c).charge, 2);
      expect(_fight(c).canCast(PlayerSpell.shield), isTrue);
      expect(_fight(c).canCast(PlayerSpell.heal), isFalse, reason: 'unknown');
    });

    test('Shield: the next miss costs no heart', () async {
      final c = await _start();
      _play(c, right: true);
      _play(c, right: true);
      _ctl(c).cast(PlayerSpell.shield);
      expect(_fight(c).shield, isTrue);
      expect(_fight(c).charge, 0);
      expect(_fight(c).casts, 1);
      expect(_fight(c).canCast(PlayerSpell.shield), isFalse);
      _answer(c, right: false);
      expect(_fight(c).playerHearts, BossFightRules.playerHearts);
      expect(_fight(c).outcome!.shielded, isTrue);
      expect(_fight(c).outcome!.taken, 0);
      expect(_fight(c).shield, isFalse);
    });

    test('Hint: two wrong choices fewer, once per round', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).rest();
      // Muddle Imp asks multiple choice; Fib Sprite left 4 charge.
      expect(_fight(c).round!.mode, QuestionType.multipleChoice);
      expect(_fight(c).canCast(PlayerSpell.hint), isTrue);
      _ctl(c).cast(PlayerSpell.hint);
      final round = _fight(c).round!;
      expect(round.hinted, isTrue);
      expect(round.removed, hasLength(BossFightRules.hintRemoves));
      expect(_fight(c).canCast(PlayerSpell.hint), isFalse);
      // A removed choice cannot be picked.
      _ctl(c).answer(round.removed.first);
      expect(_fight(c).phase, BossFightPhase.answering);
    });

    test('Hint cannot help on true or false', () async {
      final c = await _start();
      _play(c, right: true);
      _play(c, right: true);
      expect(_fight(c).canCast(PlayerSpell.hint), isFalse);
    });

    test('Heal: a heart back, never past full', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.heal);
      expect(_fight(c).canCast(PlayerSpell.heal), isFalse, reason: 'full');
      _play(c, right: false);
      expect(_fight(c).canCast(PlayerSpell.heal), isTrue);
      final charge = _fight(c).charge;
      _ctl(c).cast(PlayerSpell.heal);
      expect(_fight(c).playerHearts, BossFightRules.playerHearts);
      expect(_fight(c).charge, charge - PlayerSpell.heal.cost);
    });

    test('Power strike: the next right answer hits twice', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.powerStrike);
      _ctl(c).cast(PlayerSpell.powerStrike);
      expect(_fight(c).powerStrike, isTrue);
      _answer(c, right: false);
      expect(_fight(c).powerStrike, isTrue, reason: 'kept for a right one');
      _ctl(c).next();
      _answer(c, right: true);
      expect(_fight(c).outcome!.damage, 2);
      expect(_fight(c).enemyHearts, 2);
      expect(_fight(c).powerStrike, isFalse);
    });

    test('Anchor: only against the boss, keeps its type once', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.heal);
      _clear(c);
      _ctl(c).learn(PlayerSpell.anchor);
      expect(_fight(c).canCast(PlayerSpell.anchor), isFalse, reason: 'imp');
      _clear(c);
      _ctl(c).rest();
      expect(_fight(c).current.isBoss, isTrue);
      expect(_fight(c).canCast(PlayerSpell.anchor), isTrue);
      _ctl(c).cast(PlayerSpell.anchor);
      _answer(c, right: true);
      expect(_fight(c).outcome!.switchedTo, isNull);
      expect(_fight(c).mode, QuestionType.identification);
      expect(_fight(c).anchor, isFalse);
      _ctl(c).next();
      _answer(c, right: true);
      expect(_fight(c).outcome!.switchedTo, isNotNull);
    });
  });

  group('enemy spells', () {
    test('Fib Sprite shows Armor a round ahead, then puts it up', () async {
      final c = await _start();
      expect(_fight(c).intent, isNull);
      _play(c, right: false);
      expect(_fight(c).turn, 1);
      expect(_fight(c).intent, EnemySpell.armor);
      _play(c, right: false);
      expect(_fight(c).turn, 2);
      expect(_fight(c).effect, EnemySpell.armor);
      expect(_fight(c).armor, isTrue);
      // A right answer only breaks it.
      _answer(c, right: true);
      expect(_fight(c).outcome!.armorBroken, isTrue);
      expect(_fight(c).outcome!.damage, 0);
      expect(_fight(c).enemyHearts, 3);
      expect(_fight(c).armor, isFalse);
      expect(_fight(c).charge, 1, reason: 'still charges');
    });

    test('Armor stays up until a right answer breaks it', () async {
      final c = await _start();
      _play(c, right: true);
      _play(c, right: true);
      expect(_fight(c).armor, isTrue);
      _play(c, right: false);
      expect(_fight(c).armor, isTrue);
      expect(_fight(c).effect, isNull);
      _answer(c, right: true);
      expect(_fight(c).outcome!.armorBroken, isTrue);
    });

    test('Power strike breaks the armor and still hits once', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).learn(PlayerSpell.powerStrike);
      _clear(c);
      _ctl(c).rest();
      _clear(c);
      _ctl(c).rest();
      // The boss puts its Armor up on its sixth round.
      for (var i = 0; i < 5; i++) {
        _play(c, right: true);
      }
      expect(_fight(c).effect, EnemySpell.armor);
      final hearts = _fight(c).enemyHearts;
      _ctl(c).cast(PlayerSpell.powerStrike);
      _answer(c, right: true);
      expect(_fight(c).outcome!.armorBroken, isTrue);
      expect(_fight(c).outcome!.damage, 1);
      expect(_fight(c).enemyHearts, hearts - 1);
    });

    test('Muddle Imp regenerates on a miss', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).rest();
      _play(c, right: true);
      _play(c, right: true);
      expect(_fight(c).effect, EnemySpell.regenerate);
      expect(_fight(c).enemyHearts, 2);
      _answer(c, right: false);
      expect(_fight(c).outcome!.regenerated, isTrue);
      expect(_fight(c).enemyHearts, 3);
    });

    test('Regenerate never heals past full', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).rest();
      _play(c, right: false);
      _play(c, right: false);
      expect(_fight(c).effect, EnemySpell.regenerate);
      _answer(c, right: false);
      expect(_fight(c).outcome!.regenerated, isFalse);
      expect(_fight(c).enemyHearts, 4);
    });

    test('Blank Golem silences spells for a round', () async {
      final c = await _start();
      _clear(c);
      _ctl(c).rest();
      _clear(c);
      _ctl(c).rest();
      expect(_fight(c).charge, BossFightRules.maxCharge);
      _play(c, right: false);
      _play(c, right: false);
      expect(_fight(c).effect, EnemySpell.silence);
      expect(_fight(c).silenced, isTrue);
      for (final spell in _fight(c).known) {
        expect(_fight(c).canCast(spell), isFalse, reason: spell.label);
      }
      _ctl(c).cast(PlayerSpell.shield);
      expect(_fight(c).shield, isFalse);
      _play(c, right: true);
      expect(_fight(c).canCast(PlayerSpell.shield), isTrue);
    });

    test('the boss blinds: the next question must be typed', () async {
      final c = await _start();
      _toBoss(c);
      _play(c, right: false);
      expect(_fight(c).turn, 1);
      expect(_fight(c).effect, EnemySpell.blind);
      expect(_fight(c).round!.mode, QuestionType.identification);
      expect(_fight(c).round!.pattern, isNull);
    });

    test('the Hourglass counts down; at zero the round is missed', () async {
      final c = await _start();
      _toBoss(c);
      _play(c, right: false);
      _play(c, right: false);
      expect(_fight(c).intent, EnemySpell.hourglass);
      expect(_fight(c).secondsLeft, isNull);
      _ctl(c).tick();
      expect(_fight(c).phase, BossFightPhase.answering, reason: 'no timer');
      _play(c, right: false);
      expect(_fight(c).effect, EnemySpell.hourglass);
      expect(_fight(c).secondsLeft, BossFightRules.hourglassSeconds);
      for (var i = 1; i < BossFightRules.hourglassSeconds; i++) {
        _ctl(c).tick();
      }
      expect(_fight(c).secondsLeft, 1);
      expect(_fight(c).phase, BossFightPhase.answering);
      final hearts = _fight(c).playerHearts;
      _ctl(c).tick();
      expect(_fight(c).phase, BossFightPhase.enemyHit);
      expect(_fight(c).outcome!.timedOut, isTrue);
      expect(_fight(c).missed.last.given, isNull);
      expect(_fight(c).playerHearts, hearts - 1);
    });
  });

  group('rewards', () {
    test('a won adventure adds its XP and study points', () async {
      final c = await _start();
      final before = await _wallet(c);
      _toBoss(c);
      _clear(c);
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.won);
      // 22 right answers, 3 enemies before the boss, and the boss.
      expect(fight.xp, 22 * 10 + 3 * 20 + 50);
      expect(fight.studyPoints, 33);
      await pumpEventQueue();
      final after = await _wallet(c);
      expect(after.xp, before.xp + 330);
      expect(after.studyPoints, before.studyPoints + 33);
      expect(_fight(c).rewardFailed, isFalse);
    });

    test('a lost adventure keeps what it earned on the way', () async {
      final c = await _start();
      final before = await _wallet(c);
      _clear(c);
      _ctl(c).rest();
      while (!_fight(c).finished) {
        _play(c, right: false);
      }
      final fight = _fight(c);
      expect(fight.phase, BossFightPhase.lost);
      expect(fight.rights, greaterThan(0));
      // No boss XP, one enemy beaten.
      expect(fight.xp, fight.rights * 10 + 20);
      await pumpEventQueue();
      final after = await _wallet(c);
      expect(after.xp, before.xp + fight.xp);
      expect(after.studyPoints, before.studyPoints + fight.xp ~/ 10);
    });

    test('no right answer, nothing earned, nothing added', () async {
      final c = await _start();
      final before = await _wallet(c);
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        _play(c, right: false);
      }
      expect(_fight(c).phase, BossFightPhase.lost);
      expect(_fight(c).xp, 0);
      await pumpEventQueue();
      final after = await _wallet(c);
      expect(after.xp, before.xp);
      expect(after.studyPoints, before.studyPoints);
    });

    test('XP counts while the fight goes on', () async {
      final c = await _start();
      _play(c, right: true);
      expect(_fight(c).xp, BossFightRules.xpPerRight);
      _clear(c);
      expect(_fight(c).phase, BossFightPhase.camp);
      expect(
        _fight(c).xp,
        _fight(c).rights * BossFightRules.xpPerRight +
            BossFightRules.xpPerEnemy,
      );
    });

    test('a failed save marks the results, the fight stays', () async {
      final c = await _start(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_BrokenWallet()),
        ],
      );
      _clear(c);
      _ctl(c).rest();
      while (!_fight(c).finished) {
        _play(c, right: false);
      }
      expect(_fight(c).rewardFailed, isFalse);
      await pumpEventQueue();
      expect(_fight(c).rewardFailed, isTrue);
      expect(_fight(c).phase, BossFightPhase.lost);
    });
  });

  group('loading', () {
    test('an empty quiz has no adventure', () async {
      final c = await _open(
        config: const FakeConfig(
          scenario: FakeScenario.empty,
          latency: Duration.zero,
        ),
      );
      expect(_fight(c).isEmpty, isTrue);
      _ctl(c).start();
      expect(_fight(c).phase, BossFightPhase.ready);
      expect(_fight(c).canAnswer, isFalse);
    });

    test('a failed load is an error', () async {
      final c = await _open(
        config: const FakeConfig(
          scenario: FakeScenario.error,
          latency: Duration.zero,
        ),
      );
      expect(c.read(_provider).hasError, isTrue);
    });
  });
}
