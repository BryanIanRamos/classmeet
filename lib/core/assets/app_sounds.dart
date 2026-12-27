/// The games' sound effects (`assets/sounds/`), made by
/// `python tool/make_sounds.py`: synthesized, so they are the app's own.
///
/// This file is plain Dart (no Flutter imports) so `tool/check_assets.dart`
/// can read it.
library;

enum AppSound {
  // Every game.
  tap('tap'),
  correct('correct'),
  wrong('wrong'),

  /// One of the last seconds of a timer.
  tick('tick'),
  timeUp('time_up'),
  victory('victory'),
  defeat('defeat'),

  /// A power-up or an item is used.
  powerUp('power_up'),

  // Fights: Boss Fight and Quiz Battle.
  /// The player's blow lands.
  hit('hit'),

  /// The second, big blow of a Power strike.
  powerHit('power_hit'),

  /// The enemy's blow lands.
  hurt('hurt'),

  /// The player's shield takes the blow.
  guard('guard'),
  armorBreak('armor_break'),

  /// A power-up card pops up in full.
  cardPop('card_pop'),
  spellCast('spell_cast'),
  heal('heal'),
  enemySpell('enemy_spell'),
  enemyDown('enemy_down'),

  // Streak games: `correct`, higher for each step of the combo.
  streak2('streak_2'),
  streak3('streak_3'),
  streak4('streak_4'),
  streak5('streak_5'),

  /// A wrong answer ends a combo.
  streakLost('streak_lost'),

  // Summit Climb.
  climb('climb'),
  slip('slip'),
  pullUp('pull_up'),
  ropeFray('rope_fray'),
  storm('storm'),

  // Semester Rush.
  dice('dice'),

  /// A token lands on the next space.
  hop('hop'),
  shortcut('shortcut'),
  yourTurn('your_turn'),
  coin('coin'),
  trap('trap'),

  /// Finals week begins.
  schoolBell('school_bell');

  const AppSound(this.file);

  /// The file's name, without folder or extension.
  final String file;

  static const folder = 'assets/sounds';

  String get path => '$folder/$file.wav';
}
