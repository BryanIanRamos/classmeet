import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/battle_cards.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:classmeet/features/play/application/game_guides.dart';
import 'package:classmeet/features/play/application/play_intro_controller.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PowerCard', () {
    test('a spell card says what it does and what it costs', () {
      final card = PowerCard.spell(PlayerSpell.heal);
      expect(card.id, 'spell.heal');
      expect(card.title, 'Heal');
      expect(card.line, PlayerSpell.heal.description);
      expect(card.kicker, 'Ready to cast · 3 charge');
      expect(card.theirs, isFalse);
      expect(card.tone, PowerCardTone.sprout);
    });

    test("the friend's card is told from the user's side", () {
      final card = PowerCard.rivalCard(BattleCard.strike, 'Ara');
      expect(card.id, 'card.strike');
      expect(card.kicker, 'Ara played');
      expect(card.line, 'You lose 1 heart now.');
      expect(card.theirs, isTrue);
      for (final c in BattleCard.values) {
        expect(PowerCard.rivalEffectOf(c, 'Ara'), isNotEmpty);
      }
    });

    test('an enemy spell is a night card with its warning', () {
      final card = PowerCard.enemy(
        EnemySpell.silence,
        BossFightEnemy.blankGolem,
      );
      expect(card.id, 'enemy.silence');
      expect(card.caster, BossFightEnemy.blankGolem);
      expect(card.line, EnemySpell.silence.warning);
      expect(card.kicker, 'Blank Golem casts next');
      expect(card.tone, PowerCardTone.night);
    });

    test('every power-up has its own art', () {
      final arts = {
        for (final s in PlayerSpell.values) PlayArt.ofSpell(s),
        for (final c in BattleCard.values) PlayArt.ofCard(c),
        for (final e in EnemySpell.values) PlayArt.ofEnemy(e),
      };
      expect(arts, hasLength(13));
    });
  });

  test('each game has four guide pages', () {
    for (final guide in GameGuide.values) {
      expect(guide.pages, hasLength(4), reason: guide.name);
      for (final page in guide.pages) {
        expect(page.title, isNotEmpty);
        expect(page.body, isNotEmpty);
      }
    }
  });

  group('PlayIntroController', () {
    test('remembers guides and cards on the device', () async {
      final prefs = MemoryDevicePrefs();
      final container = ProviderContainer(
        overrides: [devicePrefsProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final intro = container.read(playIntroProvider.notifier);

      expect(
        container.read(playIntroProvider).sawGuide(GameGuide.bossFight),
        isFalse,
      );
      await intro.sawGuide(GameGuide.bossFight);
      await intro.sawCard('spell.shield');
      await intro.sawCard('card.freeze');

      final seen = container.read(playIntroProvider);
      expect(seen.sawGuide(GameGuide.bossFight), isTrue);
      expect(seen.sawGuide(GameGuide.quizBattle), isFalse);
      expect(seen.sawCard('card.freeze'), isTrue);
      expect(prefs.getString(PrefKeys.playSeenGuides), 'bossFight');
      expect(
        prefs.getString(PrefKeys.playSeenCards),
        'spell.shield,card.freeze',
      );
    });

    test('reads what an earlier launch saved', () {
      final container = ProviderContainer(
        overrides: [
          devicePrefsProvider.overrideWithValue(
            MemoryDevicePrefs({
              PrefKeys.playSeenGuides: 'quizBattle',
              PrefKeys.playSeenCards: 'enemy.armor',
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      final seen = container.read(playIntroProvider);
      expect(seen.sawGuide(GameGuide.quizBattle), isTrue);
      expect(seen.sawCard('enemy.armor'), isTrue);
      expect(seen.sawCard('spell.hint'), isFalse);
    });
  });
}
