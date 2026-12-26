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

  // Boss Fight.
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
  enemyDown('enemy_down');

  const AppSound(this.file);

  /// The file's name, without folder or extension.
  final String file;

  static const folder = 'assets/sounds';

  String get path => '$folder/$file.wav';
}
