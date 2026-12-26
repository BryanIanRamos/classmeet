import 'dart:math';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/boss_fight_controller.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/presentation/screens/boss_fight_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/game_guide_view.dart';
import 'package:classmeet/features/play/presentation/widgets/play_intro_layer.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show useSize;

/// Boss Fight's guide and power-up cards (D-47).

const _quiz = 'intro-computing';
final _route = Routes.bossFight(_quiz);
final _provider = bossFightControllerProvider((
  quizId: _quiz,
  level: BossFightLevel.normal,
));

const _guideSeen = {PrefKeys.playSeenGuides: 'bossFight'};

Future<MemoryDevicePrefs> _open(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
  // Cards wait for a tap unless a test looks at them closing by themselves.
  Duration? cardTime,
}) async {
  final prefs = MemoryDevicePrefs(saved);
  useSize(tester, const Size(428, 926));
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: _route,
    playIntros: true,
    overrides: [
      devicePrefsProvider.overrideWithValue(prefs),
      bossFightRandomProvider.overrideWithValue(Random(7)),
      bossFightClockProvider.overrideWithValue(false),
      bossFightCardTimeProvider.overrideWithValue(cardTime),
    ],
  );
  return prefs;
}

BossFightState _fight(WidgetTester tester) =>
    container(tester).read(_provider).requireValue;

BossFightController _ctl(WidgetTester tester) =>
    container(tester).read(_provider.notifier);

PowerCard? _popup(WidgetTester tester) {
  final popup = find.byType(PowerCardPopup);
  return popup.evaluate().isEmpty
      ? null
      : tester.widget<PowerCardPopup>(popup).card;
}

/// Closes the enemy's cards in full, if any are up.
Future<void> _skipEnemyCards(WidgetTester tester) async {
  while (_popup(tester)?.theirs ?? false) {
    await tester.tap(find.byKey(PowerCardPopup.doneKey));
    await tester.pumpAndSettle();
  }
}

/// Right answers (and rests at camp) until a spell's card shows, in full
/// or as a strip.
Future<void> _chargeUp(WidgetTester tester) async {
  final ctl = _ctl(tester);
  bool spellShown() {
    final full = _popup(tester);
    if (full != null && !full.theirs) return true;
    final strip = find.byType(PowerCardStrip);
    return strip.evaluate().isNotEmpty &&
        !tester.widget<PowerCardStrip>(strip).card.theirs;
  }

  for (var i = 0; i < 30 && !spellShown(); i++) {
    final fight = _fight(tester);
    if (fight.phase == BossFightPhase.camp) {
      ctl.rest();
    } else if (fight.canAnswer) {
      final round = fight.round!;
      if (round.isTyped) {
        ctl
          ..type(round.answer)
          ..submit();
      } else {
        ctl.answer(round.correctIndex);
      }
      ctl.next();
    }
    await tester.pumpAndSettle();
    await _skipEnemyCards(tester);
  }
}

Future<void> _startAdventure(WidgetTester tester) async {
  final start = find.byKey(BossFightScreen.startKey);
  await tester.ensureVisible(start);
  await tester.tap(start);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the guide opens the first time, and again from ?', (
    tester,
  ) async {
    final prefs = await _open(tester);
    expect(find.byType(GameGuideView), findsOneWidget);
    expect(find.text('Answer to attack'), findsOneWidget);

    await tester.tap(find.byKey(GameGuideView.skipKey));
    await tester.pumpAndSettle();
    expect(find.byType(GameGuideView), findsNothing);
    expect(prefs.getString(PrefKeys.playSeenGuides), 'bossFight');

    await tester.tap(find.byKey(BossFightScreen.guideKey));
    await tester.pumpAndSettle();
    expect(find.byType(GameGuideView), findsOneWidget);
  });

  testWidgets('a seen guide stays closed', (tester) async {
    await _open(tester, saved: _guideSeen);
    expect(find.byType(GameGuideView), findsNothing);
    expect(find.text(BossFightScreen.mapTitle), findsOneWidget);
  });

  testWidgets('a spell the charge pays for pops up in full, to cast', (
    tester,
  ) async {
    final prefs = await _open(tester, saved: _guideSeen);
    await _startAdventure(tester);
    await _skipEnemyCards(tester);
    await _chargeUp(tester);

    expect(_popup(tester)?.id, 'spell.shield');
    expect(find.text(PowerCardPopup.newHeading), findsOneWidget);
    expect(find.text(BossFightScreen.castNowLabel), findsOneWidget);
    await tester.tap(find.byKey(PowerCardPopup.actionKey));
    await tester.pumpAndSettle();
    expect(_fight(tester).shield, isTrue);

    // Hint was paid for at the same time: its card is next.
    expect(_popup(tester)?.id, 'spell.hint');
    await tester.tap(find.byKey(PowerCardPopup.doneKey));
    await tester.pumpAndSettle();
    expect(find.byType(PowerCardPopup), findsNothing);
    expect(
      prefs.getString(PrefKeys.playSeenCards)?.split(','),
      containsAll(['spell.shield', 'spell.hint']),
    );
  });

  testWidgets('a card seen before slides in as a strip, then goes', (
    tester,
  ) async {
    await _open(
      tester,
      saved: {
        ..._guideSeen,
        PrefKeys.playSeenCards: [
          for (final s in PlayerSpell.values) 'spell.${s.name}',
          for (final s in EnemySpell.values) 'enemy.${s.name}',
        ].join(','),
      },
    );
    await _startAdventure(tester);
    await _chargeUp(tester);

    expect(find.byType(PowerCardPopup), findsNothing);
    expect(find.byType(PowerCardStrip), findsOneWidget);
    await tester.pump(PlayIntroHost.stripTime);
    await tester.pumpAndSettle();
    expect(find.byType(PowerCardStrip), findsNothing);
  });

  testWidgets("the enemy's next spell pops up as a warning", (tester) async {
    await _open(tester, saved: _guideSeen);
    await _startAdventure(tester);
    final ctl = _ctl(tester);
    for (var i = 0; i < 30 && !(_popup(tester)?.theirs ?? false); i++) {
      final fight = _fight(tester);
      if (fight.phase == BossFightPhase.camp) {
        ctl.rest();
      } else if (fight.canAnswer) {
        // Wrong answers: no charge, so no spell cards in the way.
        final round = fight.round!;
        if (round.isTyped) {
          ctl
            ..type('${round.answer} nope')
            ..submit();
        } else {
          ctl.answer(round.correctIndex == 0 ? 1 : 0);
        }
        if (_fight(tester).playerHearts <= 1) break;
        ctl.next();
      }
      await tester.pumpAndSettle();
    }
    final card = _popup(tester);
    expect(card?.theirs, isTrue);
    expect(find.text(PowerCardPopup.theirsHeading), findsOneWidget);
    expect(card?.kicker, contains('casts next'));
  });

  /// Wrong answers (resting at camp) until the enemy's next spell is up in
  /// full.
  Future<void> toEnemyCard(WidgetTester tester) async {
    final ctl = _ctl(tester);
    for (var i = 0; i < 30 && !(_popup(tester)?.theirs ?? false); i++) {
      final fight = _fight(tester);
      if (fight.phase == BossFightPhase.camp) {
        ctl.rest();
      } else if (fight.canAnswer) {
        final round = fight.round!;
        if (round.isTyped) {
          ctl
            ..type('${round.answer} nope')
            ..submit();
        } else {
          ctl.answer(round.correctIndex == 0 ? 1 : 0);
        }
        if (_fight(tester).playerHearts <= 1) break;
        ctl.next();
      }
      // Short of the card's time: it is still up when found.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Starts the adventure without settling: a card that closes by itself
  /// is still up.
  Future<void> startShort(WidgetTester tester) async {
    final start = find.byKey(BossFightScreen.startKey);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  final seenAll = {
    ..._guideSeen,
    PrefKeys.playSeenCards: [
      for (final s in EnemySpell.values) 'enemy.${s.name}',
    ].join(','),
  };

  testWidgets('an enemy spell seen before still pops up in full', (
    tester,
  ) async {
    final prefs = await _open(tester, saved: seenAll);
    expect(prefs.getString(PrefKeys.playSeenCards), contains('enemy.'));
    await startShort(tester);
    await toEnemyCard(tester);
    expect(_popup(tester)?.theirs, isTrue);
    expect(find.byType(PowerCardStrip), findsNothing);
  });

  testWidgets('it closes by itself after a short time', (tester) async {
    await _open(tester, saved: _guideSeen, cardTime: BossFightRules.cardTime);
    await startShort(tester);
    await toEnemyCard(tester);
    expect(_popup(tester)?.theirs, isTrue);
    expect(find.byKey(PowerCardPopup.timerKey), findsOneWidget);
    expect(find.text(PowerCardPopup.tapHint), findsOneWidget);
    // Still up just before its time, gone after.
    await tester.pump(BossFightRules.cardTime - const Duration(seconds: 1));
    expect(find.byType(PowerCardPopup), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(PowerCardPopup), findsNothing);
  });

  testWidgets('a tap anywhere closes it sooner', (tester) async {
    await _open(tester, saved: _guideSeen, cardTime: BossFightRules.cardTime);
    await startShort(tester);
    await toEnemyCard(tester);
    expect(_popup(tester)?.theirs, isTrue);
    await tester.tapAt(const Offset(20, 120));
    await tester.pump();
    expect(find.byType(PowerCardPopup), findsNothing);
  });
}
