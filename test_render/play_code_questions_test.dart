import 'dart:io' as io;
import 'dart:math';

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/application/streak_run_controller.dart';
import 'package:classmeet/features/play/application/summit_climb_controller.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/screens/streak_run_screen.dart';
import 'package:classmeet/features/play/presentation/screens/summit_climb_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// Code questions (D-50) in the game modes, on the Programming Basics quiz,
/// @360 and @428 → `design/renders/code-questions/`.
///
/// ```
/// flutter test --enable-impeller test_render/play_code_questions_test.dart
/// ```
const _quiz = programmingBasicsQuizId;

final class _NoSlips implements SummitDice {
  @override
  bool chance(double p) => false;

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

  final common = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    playIntrosProvider.overrideWithValue(false),
  ];

  testWidgets('boss fight: a code round', (tester) async {
    await renderScreen(
      tester,
      'code-questions/01_boss_fight',
      const BossFightScreen(quizId: _quiz),
      overrides: [
        ...common,
        bossFightRandomProvider.overrideWith((_) => Random(3)),
        bossFightClockProvider.overrideWithValue(false),
      ],
      prepare: (tester) async {
        ProviderScope.containerOf(tester.element(find.byType(BossFightScreen)))
            .read(
              bossFightControllerProvider((
                quizId: _quiz,
                level: BossFightLevel.normal,
              )).notifier,
            )
            .start();
      },
    );
  });

  testWidgets('summit climb: a code question', (tester) async {
    await renderScreen(
      tester,
      'code-questions/02_summit_climb',
      const SummitClimbScreen(quizId: _quiz),
      overrides: [
        ...common,
        bossFightArtProvider.overrideWith((_) => file),
        summitClimbClockProvider.overrideWithValue(false),
        summitDiceProvider.overrideWithValue(_NoSlips()),
      ],
      fullPage: true,
      settle: false,
      prepare: (tester) async {
        for (var t = 0; t < 1300; t += 16) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      },
    );
  });

  testWidgets('streak run: a code question', (tester) async {
    await renderScreen(
      tester,
      'code-questions/03_streak_run',
      const StreakRunScreen(quizId: _quiz),
      overrides: [...common, streakRunClockProvider.overrideWithValue(false)],
    );
  });
}
