import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// The Summit Climb game (D-49) at its moments, on the real screen and
/// controller, to compare with the mockup in `design/renders/summit-climb/`.
///
/// ```
/// flutter test --enable-impeller test_render/play_summit_climb_test.dart
/// ```
/// → `design/renders/summit-climb-game/`.
const _quiz = 'intro-computing';

/// Classmates as the moment needs; the deck in order and Tent votes.
final class _Dice implements SummitDice {
  bool Function(double p) roll = (_) => false;

  @override
  bool chance(double p) => roll(p);

  @override
  int below(int n) => n - 1;
}

void main() {
  late rive.File file;
  setUpAll(() async {
    expect(
      await rive.RiveNative.init(),
      isNot(isA<rive.RiveNativeInitFailed>()),
    );
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  Future<void> frames(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  SummitClimbController ctl(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(SummitClimbScreen)),
  ).read(summitClimbControllerProvider(_quiz).notifier);

  SummitClimbState climb(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(SummitClimbScreen)),
  ).read(summitClimbControllerProvider(_quiz)).requireValue;

  /// Answers right or wrong and moves on, as the screen does.
  Future<void> play(WidgetTester tester, {required bool right}) async {
    final s = climb(tester);
    final q = s.question;
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (i != q.correctIndex && !s.hidden.contains(i)) i,
    ].first;
    ctl(tester).answer(right ? q.correctIndex : wrong);
    await ctl(tester).next();
    await tester.pump();
  }

  Future<void> shot(
    WidgetTester tester,
    String name,
    Future<void> Function(WidgetTester tester, _Dice dice) moment, {
    int ms = 1200,
  }) {
    final dice = _Dice();
    return renderScreen(
      tester,
      'summit-climb-game/$name',
      const SummitClimbScreen(quizId: _quiz),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        bossFightArtProvider.overrideWith((_) => file),
        summitClimbClockProvider.overrideWithValue(false),
        summitDiceProvider.overrideWithValue(dice),
        playIntrosProvider.overrideWithValue(false),
      ],
      fullPage: true,
      settle: false,
      prepare: (tester) async {
        await frames(tester, 100);
        await moment(tester, dice);
        await frames(tester, ms);
      },
    );
  }

  // Leg 2, Mika's suggestion up.
  testWidgets(
    'climb',
    (t) => shot(t, '01_climb_ask_team', (tester, dice) async {
      for (var i = 0; i < 3; i++) {
        await play(tester, right: true);
      }
      ctl(tester)
        ..vote(SummitGear.tent)
        ..leaveCamp();
      dice.roll = (p) => p == SummitMate.mika.accuracy;
      for (var i = 0; i < 4; i++) {
        ctl(tester).tick();
      }
      ctl(tester).askTeam();
    }, ms: 600),
  );
  // Jun hangs on the rope.
  testWidgets(
    'pull up',
    (t) => shot(t, '02_pull_up', (tester, dice) async {
      dice.roll = (p) =>
          p == SummitMate.mika.accuracy || p == SummitClimbRules.mateSlipChance;
      await play(tester, right: true);
      dice.roll = (_) => false;
      ctl(tester).tick();
      ctl(tester).tick();
    }, ms: 950),
  );
  testWidgets(
    'split clue',
    (t) => shot(t, '03_split_clue', (tester, dice) async {
      await play(tester, right: true);
      ctl(tester).tick();
    }),
  );
  testWidgets(
    'camp',
    (t) => shot(t, '04_camp_gear', (tester, dice) async {
      await play(tester, right: false);
      await play(tester, right: false);
      for (var i = 0; i < 3; i++) {
        await play(tester, right: true);
      }
    }),
  );
  testWidgets(
    'camp voted',
    (t) => shot(t, '05_camp_voted', (tester, dice) async {
      for (var i = 0; i < 3; i++) {
        await play(tester, right: true);
      }
      ctl(tester).vote(SummitGear.lantern);
    }),
  );
  testWidgets(
    'summit',
    (t) => shot(t, '06_summit', (tester, dice) async {
      await play(tester, right: false);
      await play(tester, right: true);
      var guard = 0;
      while (!climb(tester).finished && guard++ < 40) {
        if (climb(tester).phase == SummitPhase.camp) {
          ctl(tester)
            ..vote(SummitGear.tent)
            ..leaveCamp();
        } else {
          await play(tester, right: true);
        }
      }
    }, ms: 3000),
  );
  testWidgets(
    'stormed',
    (t) => shot(t, '07_stormed', (tester, dice) async {
      var guard = 0;
      while (!climb(tester).finished && guard++ < 20) {
        await play(tester, right: false);
      }
    }),
  );
}
