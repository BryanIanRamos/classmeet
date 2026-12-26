import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/inputs/app_answer_field.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_arena.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_fighters.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_map.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_spell_bar.dart';
import 'package:classmeet/features/play/presentation/widgets/leave_game_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_popup.dart';
import 'package:classmeet/features/play/presentation/widgets/question_hearts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Boss Fight (D-31, D-32): the map, fights against each enemy, camp, the
/// results, and the empty and error scenarios.

const _quiz = 'intro-computing';
final _route = Routes.bossFight(_quiz);
final _provider = bossFightControllerProvider((
  quizId: _quiz,
  level: BossFightLevel.normal,
));

Future<void> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  int seed = 7,
  List<Override> overrides = const [],
}) async {
  useSize(tester, const Size(428, 926));
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: _route,
    overrides: [
      bossFightRandomProvider.overrideWithValue(Random(seed)),
      bossFightClockProvider.overrideWithValue(false),
      ...overrides,
    ],
  );
}

BossFightState _fight(WidgetTester tester) =>
    container(tester).read(_provider).requireValue;

BossFightController _ctl(WidgetTester tester) =>
    container(tester).read(_provider.notifier);

/// The player's hearts, as "left/max".
String _playerHearts(WidgetTester tester) {
  final h = tester.widget<QuestionHearts>(
    find.descendant(
      of: find.byType(BossFightArena),
      matching: find.byType(QuestionHearts),
    ),
  );
  return '${h.left}/${h.max}';
}

/// The enemy's hearts as the arena writes them, "3/4".
Finder _enemyHearts(String text) =>
    find.descendant(of: find.byType(BossFightArena), matching: find.text(text));

/// Opens the map and starts the first fight through the UI.
Future<void> _start(
  WidgetTester tester, {
  int seed = 7,
  List<Override> overrides = const [],
}) async {
  await _open(tester, seed: seed, overrides: overrides);
  await tester.tap(find.byKey(BossFightScreen.startKey));
  await tester.pumpAndSettle();
}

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
    final attack = find.byKey(BossFightScreen.attackKey);
    await tester.ensureVisible(attack);
    await tester.tap(attack);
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

/// Right answers through the controller until the enemy in progress is
/// down, then to camp (or the results).
Future<void> _clear(WidgetTester tester) async {
  final ctl = _ctl(tester);
  final stage = _fight(tester).stage;
  while (_fight(tester).phase == BossFightPhase.answering &&
      _fight(tester).stage == stage) {
    final round = _fight(tester).round!;
    if (round.isTyped) {
      ctl.type(round.answer);
      ctl.submit();
    } else {
      ctl.answer(round.correctIndex);
    }
    ctl.next();
  }
  await tester.pumpAndSettle();
}

/// Pumps the screen alone at [size] and [textScale].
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
      bossFightClockProvider.overrideWithValue(false),
      playIntrosProvider.overrideWithValue(false),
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

void main() {
  setUpAll(loadAppFonts);

  group('BossFightScreen: the map', () {
    testWidgets('shows the path with hearts by quiz size, and the kit', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text(BossFightScreen.title), findsOneWidget);
      expect(find.text(BossFightScreen.mapTitle), findsOneWidget);
      final fight = _fight(tester);
      expect(find.text(BossFightScreen.mapMessageOf(fight)), findsOneWidget);
      expect(
        BossFightScreen.mapMessageOf(fight),
        'Beat 3 enemies, then the boss. '
        'Their hearts follow this quiz’s 20 questions.',
      );
      expect(find.byType(BossFightMap), findsOneWidget);
      for (final (i, stage) in fight.stages.indexed) {
        final stop = find.byKey(BossFightMap.stopKey(i));
        expect(
          find.descendant(of: stop, matching: find.text(stage.enemy.label)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: stop, matching: find.text('${stage.hearts}')),
          findsOneWidget,
        );
      }
      expect(find.text(BossFightMap.bossTag), findsOneWidget);
      expect(find.text(BossFightScreen.kitOf(fight)), findsOneWidget);
      expect(find.byType(BossFightArena), findsNothing);
    });

    testWidgets('a stop reads its enemy, type, spells, hearts and status', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      expect(
        find.bySemanticsLabel(
          'Fib Sprite, True or false · casts Armor, 3 hearts, next',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Exam Warden, Starts in Identification, then switches · casts '
          'Blind, Hourglass, Armor, 8 hearts, ahead',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('Start adventure opens the first fight', (tester) async {
      await _start(tester);
      expect(_fight(tester).phase, BossFightPhase.answering);
      expect(find.byType(BossFightMap), findsNothing);
      expect(find.byType(BossFightArena), findsOneWidget);
    });
  });

  group('BossFightScreen: a fight', () {
    testWidgets('shows the arena, both sides, the type and the question', (
      tester,
    ) async {
      await _start(tester);
      expect(find.byKey(BossFightArena.playerKey), findsOneWidget);
      expect(find.byKey(BossFightArena.enemyKey), findsOneWidget);
      expect(find.text(BossFightArena.playerLabel), findsOneWidget);
      expect(find.text('Fib Sprite'), findsOneWidget);
      expect(_playerHearts(tester), '5/5');
      expect(_enemyHearts('3/3'), findsOneWidget);
      final round = _fight(tester).round!;
      expect(
        find.descendant(
          of: find.byKey(BossFightScreen.modeKey),
          matching: find.text('True or false'),
        ),
        findsOneWidget,
      );
      expect(find.text(round.question.prompt), findsOneWidget);
      expect(find.text(BossFightRounds.trueLabel), findsOneWidget);
      expect(find.text(BossFightRounds.falseLabel), findsOneWidget);
      if (round.claim != null) {
        expect(find.text(BossFightScreen.claimHeading), findsOneWidget);
        expect(find.text(round.claim!), findsOneWidget);
      }
      expect(find.text(BossFightScreen.pickHint), findsOneWidget);
    });

    testWidgets('a right answer hits the enemy', (tester) async {
      await _start(tester);
      await _answer(tester, right: true);
      final fight = _fight(tester);
      expect(find.text('Direct hit!'), findsOneWidget);
      expect(find.text(BossFightScreen.hitMessageOf(fight)), findsOneWidget);
      expect(BossFightScreen.hitMessageOf(fight), '+1 charge.');
      expect(_enemyHearts('2/3'), findsOneWidget);
      expect(_playerHearts(tester), '5/5');
      await _continue(tester);
      expect(_fight(tester).phase, BossFightPhase.answering);
    });

    testWidgets('a wrong answer: the enemy hits back, shows the answer', (
      tester,
    ) async {
      await _start(tester);
      final round = _fight(tester).round!;
      await _answer(tester, right: false);
      expect(find.text('Fib Sprite hits back!'), findsOneWidget);
      final tapped = round.options[_fight(tester).picked!];
      expect(
        tester.widget<Text>(find.byKey(BossFightScreen.yourAnswerKey)).data,
        'Your answer: $tapped',
      );
      expect(
        find.text('Correct answer: ${round.correctText}.'),
        findsOneWidget,
      );
      expect(_playerHearts(tester), '4/5');
      expect(_enemyHearts('3/3'), findsOneWidget);
    });

    testWidgets('the attack plays, then settles', (tester) async {
      await _start(tester);
      final round = _fight(tester).round!;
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
    });

    testWidgets('a typed round: Attack waits for an answer', (tester) async {
      await _start(tester);
      await _clear(tester);
      _ctl(tester).rest();
      await _clear(tester);
      _ctl(tester).rest();
      await tester.pumpAndSettle();
      // Blank Golem asks in fill in the blanks.
      final round = _fight(tester).round!;
      expect(round.mode, QuestionType.fillInTheBlanks);
      expect(find.byType(AppAnswerField), findsOneWidget);
      expect(find.text(round.pattern!), findsOneWidget);
      final attack = find.byKey(BossFightScreen.attackKey);
      await tester.tap(attack);
      await tester.pump();
      expect(_fight(tester).phase, BossFightPhase.answering);
      await tester.enterText(find.byType(EditableText), round.answer);
      await tester.pump();
      await tester.tap(attack);
      await tester.pumpAndSettle();
      expect(_fight(tester).phase, BossFightPhase.playerHit);
      expect(
        find.text(BossFightScreen.hitMessageOf(_fight(tester))),
        findsOneWidget,
      );
      expect(find.byKey(BossFightScreen.yourAnswerKey), findsNothing);
    });

    testWidgets('a typed miss shows what was typed beside the answer', (
      tester,
    ) async {
      await _start(tester);
      await _clear(tester);
      _ctl(tester).rest();
      await _clear(tester);
      _ctl(tester).rest();
      await tester.pumpAndSettle();
      final round = _fight(tester).round!;
      expect(round.isTyped, isTrue);
      await tester.enterText(find.byType(EditableText), ' Keybord ');
      await tester.pump();
      final attack = find.byKey(BossFightScreen.attackKey);
      await tester.ensureVisible(attack);
      await tester.tap(attack);
      await tester.pumpAndSettle();
      expect(_fight(tester).phase, BossFightPhase.enemyHit);
      expect(find.text('Your answer: Keybord'), findsOneWidget);
      expect(
        find.text('Correct answer: ${round.correctText}.'),
        findsOneWidget,
      );
    });

    testWidgets('on the map the close button leaves at once', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip(BossFightScreen.closeLabel));
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(location(tester), Routes.home);
    });

    testWidgets('in a fight the close button asks first', (tester) async {
      await _start(tester);
      await _answer(tester, right: true);
      final before = _fight(tester);
      await tester.tap(find.byTooltip(BossFightScreen.closeLabel));
      await tester.pumpAndSettle();
      expect(find.text(BossFightScreen.leaveTitle), findsOneWidget);
      expect(find.text(BossFightScreen.leaveBody), findsOneWidget);

      await tester.tap(find.byKey(LeaveGameSheet.stayKey));
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsNothing);
      expect(_fight(tester).phase, before.phase);
      expect(location(tester), _route);

      await tester.tap(find.byTooltip(BossFightScreen.closeLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('Back asks too', (tester) async {
      await _start(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LeaveGameSheet), findsOneWidget);
      await tester.tap(find.byKey(LeaveGameSheet.leaveKey));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('BossFightScreen: spells', () {
    BossFightSpellState chip(WidgetTester tester, PlayerSpell spell) =>
        BossFightScreen.spellStateOf(_fight(tester), spell);

    testWidgets('the spell bar shows the charge and the known spells', (
      tester,
    ) async {
      await _start(tester);
      expect(find.byType(BossFightSpellBar), findsOneWidget);
      expect(find.text(BossFightSpellBar.chargeLabel), findsOneWidget);
      for (final spell in PlayerSpell.starting) {
        expect(find.byKey(BossFightSpellBar.spellKey(spell)), findsOneWidget);
        expect(chip(tester, spell), BossFightSpellState.off);
      }
      expect(
        find.byKey(BossFightSpellBar.spellKey(PlayerSpell.heal)),
        findsNothing,
      );
      // No spells while an outcome is on screen.
      await _answer(tester, right: true);
      expect(find.byType(BossFightSpellBar), findsNothing);
    });

    testWidgets('Shield: two right answers charge it, a tap turns it on', (
      tester,
    ) async {
      await _start(tester);
      for (var i = 0; i < 2; i++) {
        await _answer(tester, right: true);
        await _continue(tester);
      }
      expect(chip(tester, PlayerSpell.shield), BossFightSpellState.ready);
      final shield = find.byKey(BossFightSpellBar.spellKey(PlayerSpell.shield));
      await tester.tap(shield);
      await tester.pumpAndSettle();
      expect(_fight(tester).shield, isTrue);
      expect(_fight(tester).charge, 0);
      expect(chip(tester, PlayerSpell.shield), BossFightSpellState.on);
      final arena = tester.widget<BossFightArena>(find.byType(BossFightArena));
      expect(arena.shielded, isTrue);

      await _answer(tester, right: false);
      expect(find.text('Your shield held!'), findsOneWidget);
      expect(_playerHearts(tester), '5/5');
    });

    testWidgets('a grey chip does nothing', (tester) async {
      await _start(tester);
      await tester.tap(
        find.byKey(BossFightSpellBar.spellKey(PlayerSpell.shield)),
      );
      await tester.pumpAndSettle();
      expect(_fight(tester).shield, isFalse);
    });

    testWidgets('Hint takes two wrong choices away', (tester) async {
      await _start(tester);
      await _clear(tester);
      _ctl(tester).rest();
      await tester.pumpAndSettle();
      final round = _fight(tester).round!;
      expect(round.options, hasLength(4));
      await tester.tap(
        find.byKey(BossFightSpellBar.spellKey(PlayerSpell.hint)),
      );
      await tester.pumpAndSettle();
      final hinted = _fight(tester).round!;
      for (var i = 0; i < hinted.options.length; i++) {
        expect(
          find.byKey(BossFightScreen.optionKey(i)),
          hinted.removed.contains(i) ? findsNothing : findsOneWidget,
        );
      }
      expect(hinted.removed, hasLength(2));
      expect(chip(tester, PlayerSpell.hint), BossFightSpellState.off);
    });

    testWidgets('a long press tells what a spell does', (tester) async {
      await _start(tester);
      await tester.longPress(
        find.byKey(BossFightSpellBar.spellKey(PlayerSpell.shield)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(PlayerSpell.shield.description), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });
  });

  group('BossFightScreen: enemy spells', () {
    testWidgets('the enemy shows its next spell, then casts it', (
      tester,
    ) async {
      await _start(tester);
      expect(find.byKey(BossFightScreen.intentLineKey), findsNothing);
      expect(find.byKey(BossFightArena.intentKey), findsNothing);
      await _answer(tester, right: false);
      await _continue(tester);
      // Round 2: Armor comes next.
      expect(
        find.text('Next, Fib Sprite casts Armor. ${EnemySpell.armor.warning}'),
        findsOneWidget,
      );
      expect(find.byKey(BossFightArena.intentKey), findsOneWidget);
      await _answer(tester, right: false);
      await _continue(tester);
      // Round 3: Armor is up.
      expect(find.byKey(BossFightScreen.intentLineKey), findsNothing);
      expect(find.byKey(BossFightScreen.armorKey), findsOneWidget);
      expect(find.text(EnemySpell.armor.active), findsOneWidget);
      expect(
        tester.widget<BossFightArena>(find.byType(BossFightArena)).armored,
        isTrue,
      );
      await _answer(tester, right: true);
      expect(find.text('Armor broken!'), findsOneWidget);
      expect(
        find.text('Your answer broke its armor. The next one hits. +1 charge.'),
        findsOneWidget,
      );
      expect(_enemyHearts('3/3'), findsOneWidget);
    });

    testWidgets('Silence greys every spell', (tester) async {
      await _start(tester);
      await _clear(tester);
      _ctl(tester).rest();
      await _clear(tester);
      _ctl(tester).rest();
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      expect(_fight(tester).silenced, isTrue);
      expect(find.text(BossFightSpellBar.silencedLabel), findsOneWidget);
      expect(find.text(EnemySpell.silence.active), findsOneWidget);
      for (final spell in _fight(tester).known) {
        expect(
          BossFightScreen.spellStateOf(_fight(tester), spell),
          BossFightSpellState.off,
        );
      }
    });

    testWidgets('the Hourglass counts down to a miss', (tester) async {
      await _start(tester);
      for (var i = 0; i < 3; i++) {
        await _clear(tester);
        _ctl(tester).rest();
      }
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      expect(_fight(tester).effect, EnemySpell.hourglass);
      final line = find.byKey(BossFightScreen.effectKey);
      expect(
        find.descendant(of: line, matching: find.text('20 s')),
        findsOneWidget,
      );
      _ctl(tester).tick();
      await tester.pump();
      expect(
        find.descendant(of: line, matching: find.text('19 s')),
        findsOneWidget,
      );
      for (var i = 0; i < 19; i++) {
        _ctl(tester).tick();
      }
      await tester.pumpAndSettle();
      expect(find.text("Time's up!"), findsOneWidget);
      expect(find.byKey(BossFightScreen.yourAnswerKey), findsNothing);
    });

    testWidgets('the Hourglass ticks by itself', (tester) async {
      useSize(tester, const Size(428, 926));
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpHome(
        tester,
        location: _route,
        overrides: [bossFightRandomProvider.overrideWithValue(Random(7))],
      );
      _ctl(tester).start();
      for (var i = 0; i < 3; i++) {
        await _clear(tester);
        _ctl(tester).rest();
      }
      for (var i = 0; i < 3; i++) {
        final round = _fight(tester).round!;
        if (round.isTyped) {
          _ctl(tester)
            ..type('nope')
            ..submit();
        } else {
          _ctl(tester).answer(round.correctIndex == 0 ? 1 : 0);
        }
        _ctl(tester).next();
      }
      await tester.pump();
      expect(_fight(tester).secondsLeft, BossFightRules.hourglassSeconds);
      await tester.pump(const Duration(seconds: 1));
      expect(_fight(tester).secondsLeft, BossFightRules.hourglassSeconds - 1);

      // It waits while "Leave the fight?" is open.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(LeaveGameSheet), findsOneWidget);
      expect(_fight(tester).secondsLeft, BossFightRules.hourglassSeconds - 1);
      // Leave, so the clock stops with the screen.
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('BossFightScreen: camp', () {
    testWidgets('the last blow on an enemy leads to camp', (tester) async {
      final semantics = tester.ensureSemantics();
      await _start(tester);
      await _answer(tester, right: false);
      await _continue(tester);
      // Three hits and Fib Sprite's armor.
      while (_fight(tester).enemyHearts > 1 || _fight(tester).armor) {
        await _answer(tester, right: true);
        await _continue(tester);
      }
      await _answer(tester, right: true);
      expect(find.text('Fib Sprite is down. +1 charge.'), findsOneWidget);
      expect(find.text(BossFightScreen.campLabel), findsOneWidget);
      await _continue(tester);

      final fight = _fight(tester);
      expect(fight.phase, BossFightPhase.camp);
      expect(find.text('Fib Sprite defeated!'), findsOneWidget);
      expect(
        find.text('You rest at camp and get 1 heart back.'),
        findsOneWidget,
      );
      expect(find.text(BossFightScreen.rewardHeading), findsOneWidget);
      // A row of cards: the two spells on offer, then Rest.
      expect(find.byType(PowerCardView), findsNWidgets(3));
      expect(find.text('Heal'), findsOneWidget);
      expect(find.text('Costs 3 charge'), findsWidgets);
      expect(find.text('Power strike'), findsOneWidget);
      expect(find.text(BossFightScreen.restLabel), findsOneWidget);
      expect(find.text(BossFightScreen.restFullKicker), findsOneWidget);
      expect(find.text(BossFightScreen.restFullDetail), findsOneWidget);
      expect(find.text(BossFightScreen.chooseLabel), findsNWidgets(3));
      final cards = tester.getRect(find.byType(PowerCardView).first);
      expect(
        tester.getRect(find.byType(PowerCardView).last).top,
        cards.top,
        reason: 'side by side',
      );
      expect(
        find.bySemanticsLabel(
          'Fib Sprite, True or false · casts Armor, 3 hearts, defeated',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Muddle Imp, Multiple choice · casts Regenerate, 4 hearts, next',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('learning a spell goes on to the next enemy', (tester) async {
      await _start(tester);
      await _clear(tester);
      final learn = find.byKey(BossFightScreen.learnKey(PlayerSpell.heal));
      await tester.ensureVisible(learn);
      await tester.tap(learn);
      await tester.pumpAndSettle();
      final fight = _fight(tester);
      expect(fight.known, contains(PlayerSpell.heal));
      expect(fight.enemy, BossFightEnemy.muddleImp);
      expect(find.text('Muddle Imp'), findsOneWidget);
      expect(_enemyHearts('4/4'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(BossFightScreen.modeKey),
          matching: find.text('Multiple choice'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a tap on a camp card shows it in full', (tester) async {
      await _start(tester);
      await _clear(tester);
      final heal = find.widgetWithText(PowerCardView, 'Heal');
      await tester.ensureVisible(heal);
      await tester.tap(heal);
      await tester.pumpAndSettle();
      expect(find.byType(PowerCardPopup), findsOneWidget);
      expect(_fight(tester).phase, BossFightPhase.camp, reason: 'not picked');
      await tester.tap(find.byKey(PowerCardPopup.doneKey));
      await tester.pumpAndSettle();
      expect(find.byType(PowerCardPopup), findsNothing);
    });

    testWidgets('resting gives a heart back and goes on', (tester) async {
      await _start(tester);
      await _answer(tester, right: false);
      await _continue(tester);
      await _answer(tester, right: false);
      await _continue(tester);
      await _clear(tester);
      expect(find.text(BossFightScreen.restDetail), findsOneWidget);
      final rest = find.byKey(BossFightScreen.restKey);
      await tester.ensureVisible(rest);
      await tester.tap(rest);
      await tester.pumpAndSettle();
      expect(_fight(tester).stage, 1);
      expect(_playerHearts(tester), '5/5');
    });
  });

  group('BossFightScreen: a new spell from camp', () {
    final chipKey = BossFightSpellBar.spellKey(PlayerSpell.powerStrike);
    final tagKey = BossFightSpellBar.newKey(PlayerSpell.powerStrike);

    /// Clears the first enemy and taps Choose under Power strike; leaves
    /// the first frame of the next fight on screen.
    Future<void> learn(WidgetTester tester) async {
      await _start(tester);
      await _clear(tester);
      final choose = find.byKey(
        BossFightScreen.learnKey(PlayerSpell.powerStrike),
      );
      await tester.ensureVisible(choose);
      await tester.tap(choose);
      await tester.pump();
    }

    testWidgets('its chip pops in and glows, then wears a New tag', (
      tester,
    ) async {
      await learn(tester);
      expect(_fight(tester).turn, 0);
      expect(find.byKey(tagKey), findsOneWidget);
      // The pop starts smaller than the chip.
      final start = tester.getRect(find.byKey(chipKey)).width;
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      final end = tester.getRect(find.byKey(chipKey)).width;
      expect(start, lessThan(end * 0.7));
      expect(find.byKey(tagKey), findsOneWidget);
      expect(find.text(BossFightSpellBar.newLabel), findsOneWidget);
      // The other spells have no tag.
      for (final spell in PlayerSpell.starting) {
        expect(find.byKey(BossFightSpellBar.newKey(spell)), findsNothing);
      }
    });

    testWidgets('the tag stays on the next questions without the pop', (
      tester,
    ) async {
      await learn(tester);
      await tester.pumpAndSettle();
      await _answer(tester, right: false);
      await tester.tap(find.byKey(BossFightScreen.continueKey));
      await tester.pump();
      expect(_fight(tester).turn, 1);
      expect(find.byKey(tagKey), findsOneWidget);
      final width = tester.getRect(find.byKey(chipKey)).width;
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(chipKey)).width, width);
    });

    testWidgets('casting it takes the tag away', (tester) async {
      await learn(tester);
      await tester.pumpAndSettle();
      while (!_fight(tester).canCast(PlayerSpell.powerStrike)) {
        await _answer(tester, right: true);
        await _continue(tester);
      }
      expect(find.byKey(tagKey), findsOneWidget);
      await tester.tap(find.byKey(chipKey));
      await tester.pumpAndSettle();
      expect(_fight(tester).powerStrike, isTrue);
      expect(find.byKey(tagKey), findsNothing);
    });

    testWidgets('a screen reader hears it is new', (tester) async {
      final semantics = tester.ensureSemantics();
      await learn(tester);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'^Power strike, new spell, ')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('with less motion the tag shows without moving', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await learn(tester);
      expect(find.byKey(tagKey), findsOneWidget);
      final width = tester.getRect(find.byKey(chipKey)).width;
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(chipKey)).width, width);
    });
  });

  group('BossFightScreen: results', () {
    testWidgets('the boss down completes the adventure', (tester) async {
      await _start(tester);
      for (var i = 0; i < 3; i++) {
        await _clear(tester);
        _ctl(tester).rest();
      }
      await tester.pumpAndSettle();
      expect(find.text('Exam Warden'), findsOneWidget);
      expect(_enemyHearts('8/8'), findsOneWidget);
      // All but the last blow through the controller, the last on screen.
      final ctl = _ctl(tester);
      while (_fight(tester).enemyHearts > 1 || _fight(tester).armor) {
        final round = _fight(tester).round!;
        if (round.isTyped) {
          ctl.type(round.answer);
          ctl.submit();
        } else {
          ctl.answer(round.correctIndex);
        }
        ctl.next();
      }
      await tester.pumpAndSettle();
      await _answer(tester, right: true);
      final message = BossFightScreen.hitMessageOf(_fight(tester));
      expect(message, startsWith('That was the final blow.'));
      expect(find.text(message), findsOneWidget);
      expect(find.text(BossFightScreen.resultsLabel), findsOneWidget);
      await _continue(tester);
      expect(find.text(BossFightScreen.wonTitle), findsOneWidget);
      expect(find.text(BossFightScreen.rightsLabel), findsOneWidget);
      expect(find.text('4/4'), findsOneWidget);
      expect(find.text(BossFightScreen.missedHeading), findsNothing);
      final reward = find.byKey(BossFightScreen.rewardKey);
      await tester.ensureVisible(reward);
      expect(
        find.text(BossFightScreen.rewardOf(_fight(tester))),
        findsOneWidget,
      );
      expect(
        BossFightScreen.rewardOf(_fight(tester)),
        endsWith('study points'),
      );
      expect(find.text(BossFightScreen.rewardDetail), findsOneWidget);
      expect(
        BossFightScreen.rewardDetail,
        '10 XP per right answer, 20 per enemy before the boss, '
        '50 for the boss.',
      );
    });

    testWidgets('a lost adventure still shows what it earned', (tester) async {
      await _start(tester);
      await _clear(tester);
      _ctl(tester).rest();
      await tester.pumpAndSettle();
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      final fight = _fight(tester);
      expect(fight.phase, BossFightPhase.lost);
      final text = BossFightScreen.rewardOf(fight);
      expect(
        text,
        '${fight.xp} XP converted to ${fight.xp ~/ 10} study points',
      );
      await tester.ensureVisible(find.text(text));
      expect(find.text(text), findsOneWidget);
    });

    testWidgets('a failed save says the rewards were not added', (
      tester,
    ) async {
      await _start(
        tester,
        overrides: [
          walletRepositoryProvider.overrideWithValue(_BrokenWallet()),
        ],
      );
      await _clear(tester);
      _ctl(tester).rest();
      await tester.pumpAndSettle();
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      final alert = find.widgetWithText(AppAlert, BossFightScreen.rewardFailed);
      await tester.ensureVisible(alert);
      expect(alert, findsOneWidget);
      expect(find.byKey(BossFightScreen.rewardKey), findsNothing);
    });

    testWidgets('out of hearts: who stopped you, and the misses', (
      tester,
    ) async {
      await _start(tester);
      final missed = <String>[];
      final given = <String>[];
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        final round = _fight(tester).round!;
        missed.add(round.question.prompt);
        await _answer(tester, right: false);
        given.add(round.options[_fight(tester).picked!]);
        await _continue(tester);
      }
      expect(find.text('Fib Sprite stopped you'), findsOneWidget);
      expect(find.text(BossFightScreen.lostMessage), findsOneWidget);
      expect(find.text('0/4'), findsOneWidget);
      // No right answer: no XP line.
      expect(find.byKey(BossFightScreen.rewardKey), findsNothing);
      expect(find.text(BossFightScreen.missedHeading), findsOneWidget);
      for (final prompt in missed.toSet()) {
        await tester.ensureVisible(find.text(prompt).first);
        expect(find.text(prompt), findsWidgets);
      }
      for (final answer in given.toSet()) {
        expect(find.text('Your answer: $answer'), findsWidgets);
      }
    });

    testWidgets('Fight again goes back to the map, Done leaves', (
      tester,
    ) async {
      await _start(tester);
      for (var i = 0; i < BossFightRules.playerHearts; i++) {
        await _answer(tester, right: false);
        await _continue(tester);
      }
      await tester.tap(find.text(BossFightScreen.againLabel));
      await tester.pumpAndSettle();
      expect(_fight(tester).phase, BossFightPhase.ready);
      expect(find.byType(BossFightMap), findsOneWidget);

      await tester.tap(find.byKey(BossFightScreen.startKey));
      await tester.pumpAndSettle();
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
            Future<void> settle() async {
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }

            ctl.start();
            await settle();
            // Each fight: a miss, then right answers to camp; camp; on.
            while (fight().phase == BossFightPhase.answering) {
              final round = fight().round!;
              final right = fight().turn > 0;
              if (round.isTyped) {
                ctl
                  ..type(right ? round.answer : '${round.answer} nope')
                  ..submit();
              } else {
                final wrong = round.correctIndex == 0 ? 1 : 0;
                ctl.answer(right ? round.correctIndex : wrong);
              }
              await settle();
              ctl.next();
              await settle();
              if (fight().phase == BossFightPhase.camp) {
                ctl.learn(fight().offers.first);
                await settle();
              }
            }
            expect(find.text(BossFightScreen.wonTitle), findsOneWidget);
          },
        );
      }
    }
  });
}
