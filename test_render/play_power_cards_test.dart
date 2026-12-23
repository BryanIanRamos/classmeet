import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/game_guides.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/presentation/widgets/game_guide_view.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The power-up cards, their pop-up and the games' guides (D-47; no
/// Figma frame, INC-119).
void main() {
  testWidgets('cards', (tester) async {
    final cards = [
      for (final s in PlayerSpell.values) PowerCard.spell(s),
      for (final c in BattleCard.values) PowerCard.card(c),
      for (final e in EnemySpell.values) PowerCard.enemy(e, 'Fib Bot'),
    ];
    await renderScreen(
      tester,
      'play/power_cards',
      Scaffold(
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
              PowerCardStrip(
                card: PowerCard.rivalCard(BattleCard.freeze, 'Ara'),
              ),
            ],
          ),
        ),
      ),
      fullPage: true,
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
        card: PowerCard.enemy(EnemySpell.silence, 'Blank Golem'),
        onDone: () {},
      ),
    );
  });

  for (final guide in GameGuide.values) {
    testWidgets('guide ${guide.name}', (tester) async {
      await renderScreen(
        tester,
        'play/guide_${guide.name}',
        GameGuideView(guide: guide, onDone: () {}),
      );
    });
  }
}
