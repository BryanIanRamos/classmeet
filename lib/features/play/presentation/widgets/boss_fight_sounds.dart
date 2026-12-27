import '../../../../core/assets/app_sounds.dart';
import '../../application/boss_fight_controller.dart';
import '../../application/game_sounds.dart';
import 'boss_fight_actors.dart';

/// What Boss Fight sounds like: the cues for each step from one state of
/// the fight to the next.
abstract final class BossFightSounds {
  /// Every sound the fight can play, to load when it opens.
  static const all = [
    AppSound.tap,
    AppSound.correct,
    AppSound.wrong,
    AppSound.tick,
    AppSound.timeUp,
    AppSound.victory,
    AppSound.defeat,
    AppSound.hit,
    AppSound.powerHit,
    AppSound.hurt,
    AppSound.guard,
    AppSound.armorBreak,
    AppSound.cardPop,
    AppSound.spellCast,
    AppSound.heal,
    AppSound.enemySpell,
    AppSound.enemyDown,
  ];

  /// How long after the last blow a beaten enemy falls.
  static const fallDelay = Duration(milliseconds: 160);

  /// The cues of [before] → [after]. The blows land with the arena's
  /// ([BossFightStrike]); without [animate] (reduced motion) they land at
  /// once.
  static List<GameSoundCue> cuesOf(
    BossFightState? before,
    BossFightState? after, {
    required bool animate,
  }) {
    if (before == null || after == null || after.isEmpty) return const [];
    if (after.strikes > before.strikes) return _strike(after, animate);
    if (after.casts > before.casts) {
      return [
        cueNow(
          after.playerHearts > before.playerHearts
              ? AppSound.heal
              : AppSound.spellCast,
        ),
      ];
    }
    if (after.phase != before.phase) {
      return switch (after.phase) {
        BossFightPhase.won => [cueNow(AppSound.victory)],
        BossFightPhase.lost => [cueNow(AppSound.defeat)],
        BossFightPhase.camp => [
          cueNow(after.healed > 0 ? AppSound.heal : AppSound.tap),
        ],
        // A new round: from the map, from camp or after a hit.
        BossFightPhase.answering => [
          cueNow(
            after.known.length > before.known.length
                ? AppSound.spellCast
                : after.playerHearts > before.playerHearts
                ? AppSound.heal
                : after.effect != null
                ? AppSound.enemySpell
                : AppSound.tap,
          ),
        ],
        BossFightPhase.ready ||
        BossFightPhase.playerHit ||
        BossFightPhase.enemyHit => const [],
      };
    }
    return tickCue(before.secondsLeft, after.secondsLeft);
  }

  static List<GameSoundCue> _strike(BossFightState after, bool animate) {
    final outcome = after.outcome!;
    final strike = !outcome.right
        ? BossFightStrike.enemy
        : outcome.powered
        ? BossFightStrike.heroPower
        : BossFightStrike.hero;
    Duration at(int ms) => animate ? Duration(milliseconds: ms) : Duration.zero;
    if (!outcome.right) {
      return [
        cueNow(outcome.timedOut ? AppSound.timeUp : AppSound.wrong),
        (
          sound: outcome.shielded ? AppSound.guard : AppSound.hurt,
          at: at(strike.blows.last),
        ),
      ];
    }
    return [
      cueNow(AppSound.correct),
      for (final (i, ms) in strike.blows.indexed)
        (
          sound: i == 0 && outcome.armorBroken
              ? AppSound.armorBreak
              : i > 0
              ? AppSound.powerHit
              : AppSound.hit,
          at: at(ms),
        ),
      if (after.enemyHearts <= 0)
        (sound: AppSound.enemyDown, at: at(strike.blows.last) + fallDelay),
    ];
  }
}
