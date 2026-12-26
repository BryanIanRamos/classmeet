import 'dart:io' as io;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/game_guides.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/play/presentation/widgets/game_guide_view.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// The power-up cards, their pop-up and the games' guides (D-47; no
/// Figma frame, INC-119): with the glyphs, and with the Rive art (`*_rive`;
/// needs Rive's library for the host:
/// `dart run rive_native:setup --platform windows`).
void main() {
  late rive.File file;
  setUpAll(() async {
    await rive.RiveNative.init();
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  List<Override> riveArt() => [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    bossFightArtProvider.overrideWith((_) => file),
  ];

  /// Lets the pop-up's flip land and the moves play.
  Future<void> landed(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('cards', (tester) async {
    await renderScreen(
      tester,
      'play/power_cards',
      _cardSheet(),
      fullPage: true,
    );
  });

  testWidgets('cards, Rive', (tester) async {
    await renderScreen(
      tester,
      'play/power_cards_rive',
      _cardSheet(),
      fullPage: true,
      overrides: riveArt(),
      settle: false,
      prepare: landed,
    );
  });

  testWidgets('pop-up', (tester) async {
    await renderScreen(
      tester,
      'play/power_card_popup',
      PowerCardPopup(
        card: PowerCard.spell(PlayerSpell.heal),
        onDone: () {},
        actionLabel: 'Cast now',
        onAction: () {},
      ),
    );
  });

  testWidgets('pop-up, enemy', (tester) async {
    await renderScreen(
      tester,
      'play/power_card_popup_enemy',
      PowerCardPopup(
        card: PowerCard.enemy(EnemySpell.silence, BossFightEnemy.blankGolem),
        onDone: () {},
      ),
    );
  });

  testWidgets('pop-up, enemy, closes by itself (Boss Fight)', (tester) async {
    await renderScreen(
      tester,
      'play/power_card_popup_timed',
      PowerCardPopup(
        card: PowerCard.enemy(EnemySpell.armor, BossFightEnemy.fibSprite),
        onDone: () {},
        closeAfter: const Duration(seconds: 4),
        tapToClose: true,
      ),
      settle: false,
      // Dealt, then part of the bar run down.
      prepare: (tester) async {
        await landed(tester);
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      },
    );
  });

  for (final (name, card) in [
    ('heal', PowerCard.spell(PlayerSpell.heal)),
    ('shield', PowerCard.spell(PlayerSpell.shield)),
    ('enemy', PowerCard.enemy(EnemySpell.regenerate, BossFightEnemy.muddleImp)),
    (
      'boss_armor',
      PowerCard.enemy(EnemySpell.armor, BossFightEnemy.examWarden),
    ),
    ('rival', PowerCard.rivalCard(BattleCard.freeze, 'Ara')),
  ]) {
    testWidgets('pop-up $name, Rive', (tester) async {
      await renderScreen(
        tester,
        'play/power_card_popup_${name}_rive',
        PowerCardPopup(card: card, onDone: () {}),
        overrides: riveArt(),
        settle: false,
        prepare: landed,
      );
    });
  }

  for (final guide in GameGuide.values) {
    testWidgets('guide ${guide.name}', (tester) async {
      await renderScreen(
        tester,
        'play/guide_${guide.name}',
        GameGuideView(guide: guide, onDone: () {}),
      );
    });

    testWidgets('guide ${guide.name}, Rive', (tester) async {
      await renderScreen(
        tester,
        'play/guide_${guide.name}_rive',
        GameGuideView(guide: guide, onDone: () {}),
        overrides: riveArt(),
        settle: false,
        prepare: landed,
      );
    });
  }
}

/// Every card, three to a row as at a 1v1 stop, then two strips.
Widget _cardSheet() {
  final cards = [
    for (final s in PlayerSpell.values) PowerCard.spell(s),
    for (final c in BattleCard.values) PowerCard.card(c),
    for (final enemy in BossFightEnemy.values)
      for (final spell in enemy.spells) PowerCard.enemy(spell, enemy),
  ];
  return Scaffold(
    backgroundColor: Colors.white,
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (var i = 0; i < cards.length; i += 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = i; j < i + 3; j++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: j < cards.length
                            ? PowerCardView(
                                card: cards[j],
                                size: PowerCardSize.small,
                                selected: j == 1,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                ],
              ),
            ),
          PowerCardStrip(card: PowerCard.spell(PlayerSpell.powerStrike)),
          const SizedBox(height: 12),
          PowerCardStrip(card: PowerCard.rivalCard(BattleCard.freeze, 'Ara')),
        ],
      ),
    ),
  );
}
