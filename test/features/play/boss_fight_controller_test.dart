import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Boss Fight loop (D-31): a right answer hits the boss and shuffles the
/// mode, a wrong one lets the boss hit back and keeps it, and the fight ends
/// when either side is out of hearts.

const _quiz = sampleQuizId;
final _provider = bossFightControllerProvider(_quiz);

Future<ProviderContainer> _start({
  FakeConfig config = FakeConfig.instant,
  int seed = 7,
}) async {
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      bossFightRandomProvider.overrideWithValue(Random(seed)),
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

BossFightState _fight(ProviderContainer c) => c.read(_provider).requireValue;
BossFightController _ctl(ProviderContainer c) => c.read(_provider.notifier);

/// Answers the round on screen right or wrong.
void _answer(ProviderContainer c, {required bool right}) {
  final round = _fight(c).round!;
  if (round.isTyped) {
    _ctl(c).type(right ? round.answer : '${round.answer} nope');
    _ctl(c).submit();
  } else {
    final wrong = round.correctIndex == 0 ? 1 : 0;
    _ctl(c).answer(right ? round.correctIndex : wrong);
  }
}

void main() {
  test('a fight starts in multiple choice with full hearts', () async {
    final c = await _start();
    final fight = _fight(c);
    expect(fight.questions, hasLength(sampleIntroComputingQuestions.length));
    expect(fight.round, isNotNull);
    expect(fight.round!.mode, QuestionType.multipleChoice);
    expect(fight.mode, QuestionType.multipleChoice);
    expect(fight.playerHearts, BossFightRules.playerHearts);
    expect(fight.bossHearts, BossFightRules.bossHearts);
    expect(fight.phase, BossFightPhase.answering);
    expect(fight.modesFaced, {QuestionType.multipleChoice});
  });

  test('a right answer hits the boss and changes the mode', () async {
    final c = await _start();
    _answer(c, right: true);
    final fight = _fight(c);
    expect(fight.phase, BossFightPhase.playerHit);
    expect(fight.bossHearts, BossFightRules.bossHearts - 1);
    expect(fight.playerHearts, BossFightRules.playerHearts);
    expect(fight.rights, 1);
    expect(fight.strikes, 1);
    expect(fight.modeChanged, isTrue);
    final next = fight.mode;
    expect(next, isNot(QuestionType.multipleChoice));

    _ctl(c).next();
    expect(_fight(c).phase, BossFightPhase.answering);
    expect(_fight(c).round!.mode, next);
    expect(_fight(c).modesFaced, {QuestionType.multipleChoice, next});
  });

  test('a wrong answer lets the boss hit and keeps the mode', () async {
    final c = await _start();
    final before = _fight(c).round!;
    _answer(c, right: false);
    final fight = _fight(c);
    expect(fight.phase, BossFightPhase.bossHit);
    expect(fight.playerHearts, BossFightRules.playerHearts - 1);
    expect(fight.bossHearts, BossFightRules.bossHearts);
    expect(fight.missed.single, same(before));
    expect(fight.modeChanged, isFalse);

    _ctl(c).next();
    expect(_fight(c).round!.mode, QuestionType.multipleChoice);
    expect(_fight(c).round!.question, isNot(same(before.question)));
  });

  test(
    'the pattern of the brief: hit, shuffle, miss, same mode, hit',
    () async {
      final c = await _start(seed: 3);
      _answer(c, right: true);
      final shuffled = _fight(c).mode;
      _ctl(c).next();
      _answer(c, right: false);
      expect(_fight(c).mode, shuffled);
      _ctl(c).next();
      expect(_fight(c).round!.mode, shuffled);
      _answer(c, right: true);
      expect(_fight(c).phase, BossFightPhase.playerHit);
      expect(_fight(c).mode, isNot(shuffled));
    },
  );

  test('five right answers defeat the boss', () async {
    final c = await _start();
    for (var i = 0; i < BossFightRules.bossHearts; i++) {
      _answer(c, right: true);
      if (i < BossFightRules.bossHearts - 1) {
        expect(_fight(c).isFinalBlow, isFalse);
        _ctl(c).next();
      }
    }
    expect(_fight(c).bossHearts, 0);
    expect(_fight(c).isFinalBlow, isTrue);
    _ctl(c).next();
    expect(_fight(c).phase, BossFightPhase.won);
    expect(_fight(c).finished, isTrue);
    expect(_fight(c).rights, BossFightRules.bossHearts);
  });

  test('three wrong answers lose the fight', () async {
    final c = await _start();
    for (var i = 0; i < BossFightRules.playerHearts; i++) {
      _answer(c, right: false);
      _ctl(c).next();
    }
    expect(_fight(c).phase, BossFightPhase.lost);
    expect(_fight(c).missed, hasLength(BossFightRules.playerHearts));
  });

  test('an answered round ignores more answers', () async {
    final c = await _start();
    _answer(c, right: true);
    _ctl(c).answer(0);
    _ctl(c).type('x');
    _ctl(c).submit();
    expect(_fight(c).bossHearts, BossFightRules.bossHearts - 1);
    expect(_fight(c).strikes, 1);
  });

  test('a typed round waits for an answer, then checks it', () async {
    // Find a seed whose first shuffle lands on a typed mode.
    for (var seed = 0; seed < 50; seed++) {
      final c = await _start(seed: seed);
      _answer(c, right: true);
      _ctl(c).next();
      final round = _fight(c).round!;
      if (!round.isTyped) continue;
      expect(_fight(c).canSubmit, isFalse);
      _ctl(c).submit();
      expect(_fight(c).phase, BossFightPhase.answering);
      _ctl(c).type('  ${round.answer.toUpperCase()} ');
      expect(_fight(c).canSubmit, isTrue);
      _ctl(c).submit();
      expect(_fight(c).phase, BossFightPhase.playerHit);
      return;
    }
    fail('no seed reached a typed round');
  });

  test('the questions come round again until a side falls', () async {
    final c = await _start();
    // More rounds than questions: alternate so nobody falls.
    for (var i = 0; i < 30; i++) {
      final right = i.isEven && _fight(c).bossHearts > 1;
      if (!right && _fight(c).playerHearts == 1) {
        _answer(c, right: true);
      } else {
        _answer(c, right: right);
      }
      if (_fight(c).isFinalBlow) break;
      _ctl(c).next();
      expect(_fight(c).round, isNotNull);
    }
  });

  test('restart gives full hearts back', () async {
    final c = await _start();
    _answer(c, right: false);
    _ctl(c).restart();
    await c.read(_provider.future);
    expect(_fight(c).playerHearts, BossFightRules.playerHearts);
    expect(_fight(c).strikes, 0);
  });

  test('an empty quiz has no round', () async {
    final c = await _start(
      config: const FakeConfig(
        scenario: FakeScenario.empty,
        latency: Duration.zero,
      ),
    );
    expect(_fight(c).isEmpty, isTrue);
    expect(_fight(c).canAnswer, isFalse);
  });

  test('a failed load is an error', () async {
    final c = await _start(
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(c.read(_provider).hasError, isTrue);
  });
}
