import 'package:flutter/widgets.dart';

import '../../../../core/assets/app_icons.dart';
import '../../application/boss_fight_adventure.dart';

/// The glyph of each Boss Fight enemy on the map and in the arena's tag.
extension BossFightEnemyGlyph on BossFightEnemy {
  IconData get glyph => switch (this) {
    BossFightEnemy.fibSprite => AppIcons.ghost,
    BossFightEnemy.muddleImp => AppIcons.shuffle,
    BossFightEnemy.blankGolem => AppIcons.squareDashed,
    BossFightEnemy.examWarden => AppIcons.crown,
  };
}

/// The glyph of each player spell.
extension PlayerSpellGlyph on PlayerSpell {
  IconData get glyph => switch (this) {
    PlayerSpell.shield => AppIcons.shieldCheck,
    PlayerSpell.hint => AppIcons.lightbulb,
    PlayerSpell.heal => AppIcons.heartPlus,
    PlayerSpell.powerStrike => AppIcons.zap,
    PlayerSpell.anchor => AppIcons.anchor,
  };
}

/// The glyph of each enemy spell.
extension EnemySpellGlyph on EnemySpell {
  IconData get glyph => switch (this) {
    EnemySpell.armor => AppIcons.shield,
    EnemySpell.regenerate => AppIcons.heartPulse,
    EnemySpell.silence => AppIcons.volumeX,
    EnemySpell.hourglass => AppIcons.hourglass,
    EnemySpell.blind => AppIcons.eyeOff,
  };
}
