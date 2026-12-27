import '../../../../core/assets/app_sounds.dart';
import '../../application/battle_cards.dart';
import '../../application/game_sounds.dart';
import '../../application/quiz_battle_controller.dart';
import 'boss_fight_actors.dart';

/// What a Quiz Battle sounds like.
abstract final class QuizBattleSounds {
  static const all = [
    AppSound.tap,
    AppSound.correct,
    AppSound.wrong,
    AppSound.tick,
    AppSound.timeUp,
    AppSound.hit,
    AppSound.powerHit,
    AppSound.hurt,
    AppSound.guard,
    AppSound.cardPop,
    AppSound.spellCast,
    AppSound.heal,
    AppSound.enemySpell,
    AppSound.coin,
    AppSound.victory,
    AppSound.defeat,
  ];

  static List<GameSoundCue> cuesOf(
    QuizBattleState? before,
    QuizBattleState? after, {
    required bool animate,
  }) {
    if (before == null || after == null || after.round == null) return const [];
    if (after.finished) {
      if (before.finished) return const [];
      return [
        cueNow(switch (after.result) {
          BattleResult.won => AppSound.victory,
          BattleResult.lost => AppSound.defeat,
          BattleResult.draw => AppSound.correct,
        }),
      ];
    }
    if (after.roundNo != before.roundNo || after.atStop != before.atStop) {
      // The next question or stop; a Freeze is felt as it begins.
      return [cueNow(after.frozenMe ? AppSound.enemySpell : AppSound.tap)];
    }
    final cues = after.atStop
        ? _stop(before.stop!, after.stop!)
        : _round(before, after);
    if (after.strikes > before.strikes) {
      cues.addAll(_hit(after.lastHit!, animate));
    }
    if (cues.isNotEmpty) return cues;
    final choosing = after.atStop ? !after.stop!.ready : after.canAnswer;
    return choosing ? tickCue(before.secondsLeft, after.secondsLeft) : const [];
  }

  static List<GameSoundCue> _stop(BattleStop before, BattleStop after) => [
    if (after.revealed && !before.revealed)
      cueNow(switch (after.myPlayed) {
        BattleCard.heal => AppSound.heal,
        // The hit says it.
        BattleCard.strike || null => AppSound.cardPop,
        _ => AppSound.spellCast,
      })
    else if (after.bought.length > before.bought.length)
      cueNow(AppSound.coin)
    else if ((after.ready && !before.ready) || after.play != before.play)
      cueNow(AppSound.tap),
  ];

  /// A tapped answer shows at once whether it is right. A typed one does
  /// not until both are in, so its sound must not tell either.
  static List<GameSoundCue> _round(
    QuizBattleState before,
    QuizBattleState after,
  ) {
    final answered = after.myRight != null && before.myRight == null;
    final revealed = after.revealed && !before.revealed;
    final told = after.round!.isTyped || after.mySeconds == null
        ? revealed
        : answered;
    return [
      if (told)
        cueNow(
          after.mySeconds == null
              ? AppSound.timeUp
              : after.myRight!
              ? AppSound.correct
              : AppSound.wrong,
        )
      else if (answered)
        cueNow(AppSound.tap),
    ];
  }

  /// The arena's blows ([BossFightStrike]): both sides are owls, and only
  /// the user's Power strike hits twice.
  static List<GameSoundCue> _hit(BattleHit hit, bool animate) {
    final power = !hit.onMe && hit.hearts > 1;
    final blows =
        (power ? BossFightStrike.heroPower : BossFightStrike.hero).blows;
    return [
      for (final (i, ms) in blows.indexed)
        (
          sound: hit.blocked
              ? AppSound.guard
              : hit.onMe
              ? AppSound.hurt
              : i > 0
              ? AppSound.powerHit
              : AppSound.hit,
          at: animate ? Duration(milliseconds: ms) : Duration.zero,
        ),
    ];
  }
}
