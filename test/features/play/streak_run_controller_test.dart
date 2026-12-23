import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_game_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Streak Run rules (PP6/PP7, INC-101): combo scoring, lives, the clock,
/// power-ups, and saving the run at the end.

const _quiz = 'intro-computing';
final _provider = streakRunControllerProvider(_quiz);

/// A container on the instant fakes, holding the run alive.
Future<ProviderContainer> _start({
  FakeConfig config = FakeConfig.instant,
}) async {
  final container = ProviderContainer(
    overrides: [fakeConfigProvider.overrideWithValue(config)],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  container.listen(_provider, (_, _) {});
  await container.read(_provider.future);
  return container;
}

StreakRunState _run(ProviderContainer c) => c.read(_provider).requireValue;
StreakRunController _ctl(ProviderContainer c) => c.read(_provider.notifier);

/// Answers the current question right or wrong, then moves on.
Future<void> _play(ProviderContainer c, {required bool right}) async {
  final q = _run(c).question;
  final wrong = q.correctIndex == 0 ? 1 : 0;
  _ctl(c).answer(right ? q.correctIndex : wrong);
  await _ctl(c).next();
}

void main() {
  test('a run starts with 20 questions, 3 lives and the best score', () async {
    final c = await _start();
    final run = _run(c);
    expect(run.questions, hasLength(sampleIntroComputingQuestions.length));
    expect(run.questions.first.id, sampleIntroComputingQuestions.first.id);
    expect(run.lives, StreakRunRules.lives);
    expect(run.secondsLeft, StreakRunRules.secondsPerQuestion);
    expect(run.previousBest, FakeGameRepository.sampleBest);
    expect(run.score, 0);
  });

  test('right answers grow the combo and the points', () async {
    final c = await _start();
    _ctl(c).answer(_run(c).question.correctIndex);
    expect(_run(c).combo, 1);
    expect(_run(c).score, 50);
    expect(_run(c).answered, isTrue);
    await _ctl(c).next();
    _ctl(c).answer(_run(c).question.correctIndex);
    expect(_run(c).combo, 2);
    expect(_run(c).score, 150);
    expect(_run(c).bestCombo, 2);
  });

  test('a second tap on the same question changes nothing', () async {
    final c = await _start();
    _ctl(c).answer(_run(c).question.correctIndex);
    _ctl(c).answer(0);
    expect(_run(c).lives, 3);
    expect(_run(c).score, 50);
  });

  test('a wrong answer costs a life and the combo', () async {
    final c = await _start();
    await _play(c, right: true);
    await _play(c, right: false);
    final run = _run(c);
    expect(run.lives, 2);
    expect(run.combo, 0);
    expect(run.bestCombo, 1);
    final q = sampleIntroComputingQuestions[1];
    expect(run.missed.single.question.id, q.id);
    // _play picks option 0, or 1 when 0 is right.
    expect(run.missed.single.given, q.options[q.correctIndex == 0 ? 1 : 0]);
  });

  test('the clock running out counts as a miss', () async {
    final c = await _start();
    for (var i = 0; i < StreakRunRules.secondsPerQuestion; i++) {
      _ctl(c).tick();
    }
    final run = _run(c);
    expect(run.secondsLeft, 0);
    expect(run.timedOut, isTrue);
    expect(run.lives, 2);
    expect(run.missed, hasLength(1));
    expect(run.missed.single.given, isNull);
    _ctl(c).tick();
    expect(_run(c).lives, 2, reason: 'the clock stops once answered');
  });

  test('next resets the question, clock and 50/50', () async {
    final c = await _start();
    _ctl(c).tick();
    await _play(c, right: true);
    final run = _run(c);
    expect(run.index, 1);
    expect(run.secondsLeft, StreakRunRules.secondsPerQuestion);
    expect(run.answered, isFalse);
    expect(run.hidden, isEmpty);
  });

  test('three misses end the run and keep the best score', () async {
    final c = await _start();
    for (var i = 0; i < 3; i++) {
      await _play(c, right: false);
    }
    final run = _run(c);
    expect(run.finished, isTrue);
    expect(run.outOfLives, isTrue);
    expect(run.best, FakeGameRepository.sampleBest);
    expect(run.missed, hasLength(3));
  });

  test('the misses go into the Mistake Bank (D-46)', () async {
    final c = await _start();
    final bank = c.read(mistakeRepositoryProvider);
    final before = {
      for (final e in await bank.fetchMistakes()) e.questionId: e.missCount,
    };
    for (var i = 0; i < 3; i++) {
      await _play(c, right: false);
    }
    final missed = _run(c).missed.map((m) => m.question.id).toList();
    expect(missed, hasLength(3));
    await pumpEventQueue();
    final after = {for (final e in await bank.fetchMistakes()) e.questionId: e};
    for (final id in missed) {
      expect(after[id]?.missCount, (before[id] ?? 0) + 1, reason: id);
    }
    final detail = await bank.fetchMistake(missed.first);
    expect(detail.entry.questionId, missed.first);
  });

  test('a full run saves a new best and adds the study points', () async {
    final c = await _start();
    final before = await c.read(walletRepositoryProvider).fetchWallet();
    for (var i = 0; i < sampleIntroComputingQuestions.length; i++) {
      await _play(c, right: true);
    }
    final run = _run(c);
    // 50 x (1 + 2 + 3 + 4 + 5 x 16).
    expect(run.score, 4500);
    expect(run.xp, 450);
    expect(run.studyPoints, 45);
    expect(run.bestCombo, 20);
    expect(run.finished, isTrue);
    expect(run.outOfLives, isFalse);
    expect(run.best, 4500);
    final after = await c.read(walletRepositoryProvider).fetchWallet();
    expect(after.studyPoints, before.studyPoints + 45);
    expect(after.xp, before.xp + 450);
  });

  test('power-ups cost points, work once and need points', () async {
    final c = await _start();
    expect(_run(c).canUse(StreakPower.skip), isFalse, reason: 'no points');
    await _play(c, right: true); // 50 points, now question 2.

    await _ctl(c).use(StreakPower.fiftyFifty);
    var run = _run(c);
    expect(run.score, 40);
    expect(run.hidden, hasLength(2));
    expect(run.hidden, isNot(contains(run.question.correctIndex)));
    expect(run.canUse(StreakPower.fiftyFifty), isFalse);
    _ctl(c).answer(run.hidden.first);
    expect(_run(c).answered, isFalse, reason: 'a removed answer is inert');

    await _ctl(c).use(StreakPower.moreTime);
    run = _run(c);
    expect(run.secondsLeft, 25);
    expect(run.score, 30);

    await _ctl(c).use(StreakPower.skip);
    run = _run(c);
    expect(run.index, 2);
    expect(run.score, 20);
    expect(run.missed, isEmpty);
    expect(run.lives, 3);
    expect(run.used, StreakPower.values.toSet());
  });

  test('50/50 needs more than two answers', () async {
    final c = await _start();
    for (var i = 0; i < 3; i++) {
      await _play(c, right: true);
    }
    // Question 4 is true or false.
    expect(_run(c).question.options, hasLength(2));
    expect(_run(c).canUse(StreakPower.fiftyFifty), isFalse);
    expect(_run(c).canUse(StreakPower.moreTime), isTrue);
  });

  test('restart plays again from the first question', () async {
    final c = await _start();
    await _play(c, right: false);
    _ctl(c).restart();
    final run = await c.read(_provider.future);
    expect(run.index, 0);
    expect(run.lives, 3);
    expect(run.missed, isEmpty);
  });

  test('the empty scenario has no questions and no best', () async {
    final c = await _start(
      config: const FakeConfig(scenario: FakeScenario.empty),
    );
    expect(_run(c).questions, isEmpty);
    expect(_run(c).previousBest, 0);
    _ctl(c).tick();
    expect(_run(c).secondsLeft, StreakRunRules.secondsPerQuestion);
  });
}
