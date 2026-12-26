import 'battle_cards.dart';
import 'boss_fight_adventure.dart';

/// A power-up card's colour family (D-47); the card turns it into tokens.
/// [night] is the other side's: an enemy's spell.
enum PowerCardTone { sky, sage, talon, sprout, ember, plume, grey, night }

/// What a card's picture shows (D-47): a power-up, or a page of a game's
/// guide. The Rive props artboard picks its prop by this order
/// ([index]), so new ones go at the end.
enum PlayArt {
  shield,
  hint,
  heal,
  powerStrike,
  anchor,
  freeze,
  strike,
  reverse,
  armor,
  regenerate,
  silence,
  hourglass,
  blind,

  /// Guide pages.
  attack,
  charge,
  warning,
  camp,
  cards,
  trophy;

  /// The art of [spell].
  static PlayArt ofSpell(PlayerSpell spell) => switch (spell) {
    PlayerSpell.shield => shield,
    PlayerSpell.hint => hint,
    PlayerSpell.heal => heal,
    PlayerSpell.powerStrike => powerStrike,
    PlayerSpell.anchor => anchor,
  };

  /// The art of [card].
  static PlayArt ofCard(BattleCard card) => switch (card) {
    BattleCard.shield => shield,
    BattleCard.freeze => freeze,
    BattleCard.hint => hint,
    BattleCard.heal => heal,
    BattleCard.strike => strike,
    BattleCard.reverse => reverse,
    BattleCard.powerStrike => powerStrike,
  };

  /// The art of [spell].
  static PlayArt ofEnemy(EnemySpell spell) => switch (spell) {
    EnemySpell.armor => armor,
    EnemySpell.regenerate => regenerate,
    EnemySpell.silence => silence,
    EnemySpell.hourglass => hourglass,
    EnemySpell.blind => blind,
  };

  /// The colour of a power-up with this art.
  PowerCardTone get tone => switch (this) {
    shield => PowerCardTone.sage,
    hint => PowerCardTone.talon,
    heal => PowerCardTone.sprout,
    powerStrike => PowerCardTone.ember,
    anchor || freeze => PowerCardTone.sky,
    strike => PowerCardTone.plume,
    reverse => PowerCardTone.grey,
    armor || regenerate || silence || hourglass || blind => PowerCardTone.night,
    attack => PowerCardTone.sky,
    charge || cards || camp => PowerCardTone.talon,
    warning => PowerCardTone.night,
    trophy => PowerCardTone.sprout,
  };
}

/// A power-up as a card (D-47): its name, what it does in one line, a small
/// line above the name ([kicker]: "Ready to cast", "Ara played") and its
/// art. Cards with the same [id] are the same power-up, whoever holds it:
/// the device remembers which ids it has shown in full.
final class PowerCard {
  const PowerCard({
    required this.id,
    required this.title,
    required this.line,
    required this.art,
    this.kicker,
    this.theirs = false,
    this.caster,
  });

  /// A Boss Fight spell, ready to cast.
  factory PowerCard.spell(PlayerSpell spell) => PowerCard(
    id: 'spell.${spell.name}',
    title: spell.label,
    line: spell.description,
    art: PlayArt.ofSpell(spell),
    kicker: '$readyKicker · ${spell.cost} charge',
  );

  /// A 1v1 card in the user's hand or on offer.
  factory PowerCard.card(BattleCard card, {String? kicker}) => PowerCard(
    id: 'card.${card.name}',
    title: card.label,
    line: card.effect,
    art: PlayArt.ofCard(card),
    kicker: kicker,
  );

  /// A 1v1 card the friend [rival] played, told from the user's side.
  factory PowerCard.rivalCard(BattleCard card, String rival) => PowerCard(
    id: 'card.${card.name}',
    title: card.label,
    line: rivalEffectOf(card, rival),
    art: PlayArt.ofCard(card),
    kicker: '$rival played',
    theirs: true,
  );

  /// The spell [enemy] casts on the next question.
  factory PowerCard.enemy(EnemySpell spell, BossFightEnemy enemy) => PowerCard(
    id: 'enemy.${spell.name}',
    title: spell.label,
    line: spell.warning,
    art: PlayArt.ofEnemy(spell),
    kicker: '${enemy.label} casts next',
    theirs: true,
    caster: enemy,
  );

  final String id;
  final String title;
  final String line;
  final PlayArt art;
  final String? kicker;

  /// The other side's power-up: worded as what it does to the user.
  final bool theirs;

  /// The enemy that casts it, for an enemy's spell: its picture shows that
  /// enemy, since spells are shared (the boss casts Armor too).
  final BossFightEnemy? caster;

  PowerCardTone get tone => art.tone;

  static const readyKicker = 'Ready to cast';

  /// What the friend's [card] does, from the user's side.
  static String rivalEffectOf(BattleCard card, String rival) => switch (card) {
    BattleCard.shield => 'Blocks your next hit on $rival.',
    BattleCard.freeze =>
      'Your next answer unlocks ${BattleCardRules.freezeSeconds} seconds late.',
    BattleCard.hint => "$rival's next question is easier.",
    BattleCard.heal => '$rival gets 1 heart back.',
    BattleCard.strike => 'You lose 1 heart now.',
    BattleCard.reverse => 'Your next hit on $rival lands on you.',
    BattleCard.powerStrike => "$rival's next winning answer hits twice.",
  };

  @override
  String toString() => 'PowerCard($id)';
}
