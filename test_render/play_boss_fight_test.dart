import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

const _quiz = 'intro-computing';

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BossFightScreen)));

BossFightController _ctl(WidgetTester tester) =>
    _container(tester).read(bossFightControllerProvider(_quiz).notifier);

BossFightState _fight(WidgetTester tester) =>
    _container(tester).read(bossFightControllerProvider(_quiz)).requireValue;

/// Answers the round on screen, right or wrong.
void _answer(WidgetTester tester, {required bool right}) {
  final round = _fight(tester).round!;
  if (round.isTyped) {
    _ctl(tester).type(right ? round.answer : '${round.answer} nope');
    _ctl(tester).submit();
  } else {
    _ctl(
      tester,
    ).answer(right ? round.correctIndex : (round.correctIndex == 0 ? 1 : 0));
  }
}

/// Hits the boss until a round comes in [mode] (at most four hits).
void _reach(WidgetTester tester, bool Function(BossFightState) done) {
  for (var i = 0; i < 4 && !done(_fight(tester)); i++) {
    _answer(tester, right: true);
    _ctl(tester).next();
  }
}

/// Boss Fight (D-31, no Figma frame): the states to look at by eye.
void main() {
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    // A new die per pump, so both sizes play the same fight.
    bossFightRandomProvider.overrideWith((_) => Random(3)),
  ];
  const screen = BossFightScreen(quizId: _quiz);

  testWidgets('boss fight: first round', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/01_first_round',
      screen,
      overrides: overrides,
    );
  });

  testWidgets('boss fight: a hit', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/02_hit',
      screen,
      overrides: overrides,
      prepare: (tester) async => _answer(tester, right: true),
    );
  });

  testWidgets('boss fight: the boss hits back', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/03_boss_hits',
      screen,
      overrides: overrides,
      prepare: (tester) async => _answer(tester, right: false),
    );
  });

  testWidgets('boss fight: a fill-in round', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/04_fill_in',
      screen,
      overrides: overrides,
      prepare: (tester) async =>
          _reach(tester, (f) => f.round!.mode == QuestionType.fillInTheBlanks),
    );
  });

  testWidgets('boss fight: an identification round', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/05_identification',
      screen,
      overrides: overrides,
      prepare: (tester) async =>
          _reach(tester, (f) => f.round!.mode == QuestionType.identification),
    );
  });

  testWidgets('boss fight: a true or false round', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/06_true_false',
      screen,
      overrides: overrides,
      prepare: (tester) async =>
          _reach(tester, (f) => f.round!.mode == QuestionType.trueOrFalse),
    );
  });

  testWidgets('boss fight: won', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/07_won',
      screen,
      overrides: overrides,
      prepare: (tester) async {
        _answer(tester, right: false);
        _ctl(tester).next();
        for (var i = 0; i < BossFightRules.bossHearts; i++) {
          _answer(tester, right: true);
          _ctl(tester).next();
        }
      },
    );
  });

  testWidgets('boss fight: lost', (tester) async {
    await renderScreen(
      tester,
      'boss-fight/08_lost',
      screen,
      overrides: overrides,
      fullPage: true,
      prepare: (tester) async {
        _answer(tester, right: true);
        _ctl(tester).next();
        for (var i = 0; i < BossFightRules.playerHearts; i++) {
          _answer(tester, right: false);
          _ctl(tester).next();
        }
      },
    );
  });
}
