import 'battle_cards.dart';
import 'power_cards.dart';
import 'quiz_battle_controller.dart';

/// One page of a game's how-to-play guide (D-47).
final class GuidePage {
  const GuidePage({required this.title, required this.body, required this.art});

  final String title;
  final String body;
  final PlayArt art;
}

/// The games with a how-to-play guide (D-47): shown the first time each
/// opens on this device, and again from the ? in its top bar.
enum GameGuide {
  bossFight('Boss Fight'),
  quizBattle('Quiz Battle');

  const GameGuide(this.label);

  final String label;

  /// Its pages, in order.
  List<GuidePage> get pages => switch (this) {
    bossFight => const [
      GuidePage(
        title: 'Answer to attack',
        body:
            'A right answer hits the enemy. Miss, and it hits you back. '
            "Don't run out of hearts.",
        art: PlayArt.attack,
      ),
      GuidePage(
        title: 'Charge your spells',
        body:
            'Right answers fill your Charge. When a spell is ready, '
            'its card pops up: tap the spell to cast it.',
        art: PlayArt.charge,
      ),
      GuidePage(
        title: 'Watch the enemy',
        body:
            'Enemies cast spells too. Their card shows what comes on the '
            'next question, so you can get ready.',
        art: PlayArt.warning,
      ),
      GuidePage(
        title: 'Rest, learn, win',
        body:
            'After each enemy, rest at camp and learn a new spell. '
            'The boss keeps changing the question type.',
        art: PlayArt.camp,
      ),
    ],
    quizBattle => const [
      GuidePage(
        title: 'Right and fast',
        body:
            'Answer right before your friend to hit them. Right but '
            'slower still earns points.',
        art: PlayArt.attack,
      ),
      GuidePage(
        title: 'Card stops',
        body:
            'Between questions, spend your points on cards. '
            'The first stop gives you one for free.',
        art: PlayArt.cards,
      ),
      GuidePage(
        title: 'Play one card',
        body:
            'Pick one card from your hand to play. Both cards flip at '
            'once, and Strikes land last.',
        art: PlayArt.strike,
      ),
      GuidePage(
        title: 'Last one standing',
        body:
            'You each have ${BattleCardRules.hearts} hearts. Run out and '
            'you lose; after ${QuizBattleRules.maxRounds} questions, most '
            'hearts wins.',
        art: PlayArt.trophy,
      ),
    ],
  };
}
