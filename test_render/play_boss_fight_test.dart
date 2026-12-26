import 'dart:math';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

const _quiz = 'intro-computing';

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BossFightScreen)));

BossFightController _ctl(WidgetTester tester) => _container(tester).read(
  bossFightControllerProvider((
    quizId: _quiz,
    level: BossFightLevel.normal,
  )).notifier,
);

BossFightState _fight(WidgetTester tester) => _container(tester)
    .read(
      bossFightControllerProvider((
        quizId: _quiz,
        level: BossFightLevel.normal,
      )),
    )
    .requireValue;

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

/// Answers and moves on.
void _play(WidgetTester tester, {required bool right}) {
  _answer(tester, right: right);
  _ctl(tester).next();
}

/// Right answers until the enemy in progress is down.
void _clear(WidgetTester tester) {
  final stage = _fight(tester).stage;
  while (_fight(tester).phase == BossFightPhase.answering &&
      _fight(tester).stage == stage) {
    _play(tester, right: true);
  }
}

/// From the map to fight [stage], resting at each camp.
void _toStage(WidgetTester tester, int stage) {
  _ctl(tester).start();
  while (_fight(tester).stage < stage) {
    _clear(tester);
    _ctl(tester).rest();
  }
}

/// Boss Fight (D-31, D-32, no Figma frame): the states to look at by eye.
void main() {
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    // A new die per pump, so both sizes play the same fight.
    bossFightRandomProvider.overrideWith((_) => Random(3)),
    bossFightClockProvider.overrideWithValue(false),
    playIntrosProvider.overrideWithValue(false),
  ];
  const screen = BossFightScreen(quizId: _quiz);

  Future<void> render(
    WidgetTester tester,
    String name,
    void Function(WidgetTester tester)? prepare, {
    bool fullPage = false,
  }) => renderScreen(
    tester,
    'boss-fight/$name',
    screen,
    overrides: overrides,
    fullPage: fullPage,
    prepare: prepare == null ? null : (tester) async => prepare(tester),
  );

  testWidgets('boss fight: the map', (tester) async {
    await render(tester, '01_map', null, fullPage: true);
  });

  testWidgets('boss fight: the first round', (tester) async {
    await render(tester, '02_first_round', (t) => _ctl(t).start());
  });

  testWidgets('boss fight: a hit', (tester) async {
    await render(tester, '03_hit', (t) {
      _ctl(t).start();
      _answer(t, right: true);
    });
  });

  testWidgets('boss fight: the enemy hits back', (tester) async {
    await render(tester, '04_enemy_hits', (t) {
      _ctl(t).start();
      _answer(t, right: false);
    });
  });

  testWidgets('boss fight: camp', (tester) async {
    await render(tester, '05_camp', (t) {
      _ctl(t).start();
      _play(t, right: false);
      _play(t, right: false);
      _clear(t);
    }, fullPage: true);
  });

  testWidgets('boss fight: Muddle Imp, multiple choice', (tester) async {
    await render(tester, '06_multiple_choice', (t) => _toStage(t, 1));
  });

  testWidgets('boss fight: Blank Golem, fill in the blanks', (tester) async {
    await render(tester, '07_fill_in', (t) => _toStage(t, 2));
  });

  testWidgets('boss fight: the boss, identification', (tester) async {
    await render(tester, '08_boss', (t) => _toStage(t, 3));
  });

  testWidgets('boss fight: a typed miss shows what was typed', (tester) async {
    await render(tester, '11_typed_miss', (t) {
      _toStage(t, 3);
      _ctl(t).type('Central unit');
      _ctl(t).submit();
    });
  });

  testWidgets('boss fight: won', (tester) async {
    await render(tester, '09_won', (t) {
      _toStage(t, 3);
      _clear(t);
    });
  });

  testWidgets('boss fight: lost', (tester) async {
    await render(tester, '10_lost', (t) {
      _toStage(t, 1);
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        _play(t, right: false);
      }
    }, fullPage: true);
  });

  testWidgets('boss fight: a spell from camp, New', (tester) async {
    await render(tester, '12_new_spell', (t) {
      _ctl(t).start();
      _clear(t);
      _ctl(t).learn(PlayerSpell.powerStrike);
    });
  });
}
