import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_answer_field.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_arena.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_fighters.dart';
import 'package:classmeet/features/play/presentation/widgets/question_hearts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Boss Fight (D-31): the arena, a round in each mode, hits both ways, the
/// results, and the empty and error scenarios.

const _quiz = 'intro-computing';
final _route = Routes.bossFight(_quiz);
final _provider = bossFightControllerProvider(_quiz);

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  int seed = 7,
}) async {
  useSize(tester, const Size(428, 926));
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: _route,
    overrides: [bossFightRandomProvider.overrideWithValue(Random(seed))],
  );
}

BossFightState _fight(WidgetTester tester) =>
    container(tester).read(_provider).requireValue;

/// The hearts of the player (first) and the boss (second).
List<String> _hearts(WidgetTester tester) => [
  for (final h in tester.widgetList<QuestionHearts>(
    find.byType(QuestionHearts),
  ))
    '${h.left}/${h.max}',
];

/// Answers the round on screen through the UI, right or wrong; leaves the
/// outcome on screen.
Future<void> _answer(WidgetTester tester, {required bool right}) async {
  final round = _fight(tester).round!;
  if (round.isTyped) {
    await tester.enterText(
      find.byType(EditableText),
      right ? round.answer : '${round.answer} nope',
    );
    await tester.pump();
    await tester.tap(find.byKey(BossFightScreen.attackKey));
  } else {
    final wrong = round.correctIndex == 0 ? 1 : 0;
    final option = find.byKey(
      BossFightScreen.optionKey(right ? round.correctIndex : wrong),
    );
    await tester.ensureVisible(option);
    await tester.tap(option);
  }
  await tester.pumpAndSettle();
}

Future<void> _continue(WidgetTester tester) async {
  await tester.tap(find.byKey(BossFightScreen.continueKey));
  await tester.pumpAndSettle();
}

/// Pumps the fight alone at [size] and [textScale].
Future<ProviderContainer> _pumpAlone(
  WidgetTester tester, {
  required Size size,
  required double textScale,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(FakeConfig.instant),
      initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      bossFightRandomProvider.overrideWithValue(Random(7)),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const BossFightScreen(quizId: _quiz),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUpAll(loadAppFonts);

  group('BossFightScreen: the fight', () {
    testWidgets('shows the arena, both hearts, the mode and the question', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text(BossFightScreen.title), findsOneWidget);
      expect(find.byType(BossFightArena), findsOneWidget);
      expect(find.byKey(BossFightArena.playerKey), findsOneWidget);
      expect(find.byKey(BossFightArena.bossKey), findsOneWidget);
      expect(_hearts(tester), ['3/3', '5/5']);
      final round = _fight(tester).round!;
      expect(round.mode, QuestionType.multipleChoice);
      expect(
        find.descendant(
          of: find.byKey(BossFightScreen.modeKey),
          matching: find.text('Multiple choice'),
        ),
        findsOneWidget,
      );
      expect(find.text(round.question.prompt), findsOneWidget);
      for (final option in round.options) {
        expect(find.text(option), findsOneWidget);
      }
      expect(find.text(BossFightScreen.pickHint), findsOneWidget);
    });

    testWidgets('a right answer hits the boss and the mode changes', (
      tester,
    ) async {
      await _open(tester);
      await _answer(tester, right: true);
      expect(find.text(BossFightScreen.hitTitle), findsOneWidget);
      final fight = _fight(tester);
      expect(find.text(BossFightScreen.hitMessageOf(fight)), findsOneWidget);
      expect(_hearts(tester), ['3/3', '4/5']);
      await _continue(tester);
      expect(
        find.descendant(
          of: find.byKey(BossFightScreen.modeKey),
          matching: find.text(fight.mode.label),
        ),
        findsOneWidget,
      );
      expect(_fight(tester).round!.mode, isNot(QuestionType.multipleChoice));
    });

    testWidgets('a wrong answer: the boss hits back and shows the answer', (
      tester,
    ) async {
      await _open(tester);
      final round = _fight(tester).round!;
      await _answer(tester, right: false);
      expect(find.text(BossFightScreen.missTitle), findsOneWidget);
      expect(
        find.textContaining('Correct answer: ${round.correctText}.'),
        findsOneWidget,
      );
      expect(_hearts(tester), ['2/3', '5/5']);
      await _continue(tester);
      expect(_fight(tester).round!.mode, QuestionType.multipleChoice);
    });

    testWidgets('the attack plays, then settles', (tester) async {
      await _open(tester);
      final round = _fight(tester).round!;
      final boss = find.byKey(BossFightArena.bossKey);
      // The key is on the moving transform: measure the fighter inside.
      final player = find.descendant(
        of: find.byKey(BossFightArena.playerKey),
        matching: find.byType(BossFightHero),
      );
      final start = tester.getTopLeft(player);
      await tester.tap(
        find.byKey(BossFightScreen.optionKey(round.correctIndex)),
      );
      await tester.pump();
      await tester.pump(BossFightArena.strikeDuration * 0.4);
      expect(tester.getTopLeft(player).dx, greaterThan(start.dx));
      expect(find.text(BossFightArena.damageText), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(player), start);
      expect(find.text(BossFightArena.damageText), findsNothing);
      expect(boss, findsOneWidget);
    });

    testWidgets('a typed round: Attack waits for an answer', (tester) async {
      // A seed whose first shuffle lands on a typed mode.
      for (var seed = 0; seed < 40; seed++) {
        await _open(tester, seed: seed);
        await _answer(tester, right: true);
        await _continue(tester);
        final round = _fight(tester).round!;
        if (!round.isTyped) continue;
        expect(find.byType(AppAnswerField), findsOneWidget);
        if (round.pattern != null) {
          expect(find.text(round.pattern!), findsOneWidget);
        }
        final attack = find.byKey(BossFightScreen.attackKey);
        await tester.tap(attack);
        await tester.pump();
        expect(_fight(tester).phase, BossFightPhase.answering);
        await tester.enterText(find.byType(EditableText), round.answer);
        await tester.pump();
        await tester.tap(attack);
        await tester.pumpAndSettle();
        expect(find.text(BossFightScreen.hitTitle), findsOneWidget);
        return;
      }
      fail('no seed reached a typed round');
    });

    testWidgets('a true or false round asks about an answer', (tester) async {
      for (var seed = 0; seed < 40; seed++) {
        await _open(tester, seed: seed);
        await _answer(tester, right: true);
        await _continue(tester);
        final round = _fight(tester).round!;
        if (round.mode != QuestionType.trueOrFalse || round.claim == null) {
          continue;
        }
        expect(find.text(BossFightScreen.claimHeading), findsOneWidget);
        expect(find.text(round.claim!), findsOneWidget);
        expect(find.text(BossFightRounds.trueLabel), findsOneWidget);
        expect(find.text(BossFightRounds.falseLabel), findsOneWidget);
        return;
      }
      fail('no seed reached a true or false round');
    });

    testWidgets('the close button leaves the fight', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip(BossFightScreen.closeLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('BossFightScreen: results', () {
    testWidgets('five hits defeat the boss', (tester) async {
      await _open(tester);
      for (var i = 0; i < BossFightRules.bossHearts; i++) {
        await _answer(tester, right: true);
        if (i == BossFightRules.bossHearts - 1) {
          expect(find.text(BossFightScreen.resultsLabel), findsOneWidget);
        }
        await _continue(tester);
      }
      expect(find.text(BossFightScreen.wonTitle), findsOneWidget);
      expect(find.text(BossFightScreen.rightsLabel), findsOneWidget);
      expect(find.text(BossFightScreen.missedHeading), findsNothing);
      expect(_hearts(tester), ['3/3', '0/5']);
    });

    testWidgets('three misses lose, and the misses are listed', (tester) async {
      await _open(tester);
      final missed = <String>[];
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        missed.add(_fight(tester).round!.question.prompt);
        await _answer(tester, right: false);
        await _continue(tester);
      }
      expect(find.text(BossFightScreen.lostTitle), findsOneWidget);
      expect(find.text(BossFightScreen.missedHeading), findsOneWidget);
      for (final prompt in missed) {
        await tester.ensureVisible(find.text(prompt));
        expect(find.text(prompt), findsOneWidget);
      }
    });

    testWidgets('Fight again starts over, Done leaves', (tester) async {
      await _open(tester);
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      await tester.tap(find.text(BossFightScreen.againLabel));
      await tester.pumpAndSettle();
      expect(_fight(tester).phase, BossFightPhase.answering);
      expect(_hearts(tester), ['3/3', '5/5']);

      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      await tester.tap(find.text(BossFightScreen.doneLabel));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('BossFightScreen: scenarios', () {
    testWidgets('empty: no questions to fight with', (tester) async {
      await _open(tester, config: emptyConfig);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(BossFightScreen.noQuestionsTitle), findsOneWidget);
    });

    testWidgets('error: the error state with a retry', (tester) async {
      await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('BossFightScreen: layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            final container = await _pumpAlone(
              tester,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            final ctl = container.read(_provider.notifier);
            BossFightState fight() => container.read(_provider).requireValue;

            // Every mode the sample quiz reaches, then a miss and the end.
            for (var i = 0; i < BossFightRules.bossHearts - 1; i++) {
              final round = fight().round!;
              if (round.isTyped) {
                ctl.type(round.answer);
                ctl.submit();
              } else {
                ctl.answer(round.correctIndex);
              }
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              ctl.next();
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
            for (var i = 0; i < BossFightRules.playerHearts; i++) {
              final round = fight().round!;
              if (round.isTyped) {
                ctl.type('${round.answer} nope');
                ctl.submit();
              } else {
                ctl.answer(round.correctIndex == 0 ? 1 : 0);
              }
              await tester.pumpAndSettle();
              ctl.next();
              await tester.pumpAndSettle();
            }
            expect(find.text(BossFightScreen.lostTitle), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
