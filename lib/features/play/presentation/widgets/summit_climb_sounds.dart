import '../../../../core/assets/app_sounds.dart';
import '../../application/game_sounds.dart';
import '../../application/summit_climb_controller.dart';

/// What Summit Climb sounds like.
abstract final class SummitClimbSounds {
  static const all = [
    AppSound.tap,
    AppSound.correct,
    AppSound.wrong,
    AppSound.tick,
    AppSound.timeUp,
    AppSound.powerUp,
    AppSound.heal,
    AppSound.climb,
    AppSound.slip,
    AppSound.pullUp,
    AppSound.ropeFray,
    AppSound.storm,
    AppSound.victory,
    AppSound.defeat,
  ];

  /// After the climb, before what it leads to: a slip, a camp, the summit.
  static const afterClimb = Duration(milliseconds: 550);

  /// After the rope snaps or the storm hits, before the end's tune.
  static const afterFall = Duration(milliseconds: 900);

  static List<GameSoundCue> cuesOf(
    SummitClimbState? before,
    SummitClimbState? after,
  ) {
    if (before == null || after == null || after.deck.isEmpty) return const [];
    if (after.phase != before.phase || after.drawn != before.drawn) {
      return _step(before, after);
    }
    if (after.gear != before.gear) return [cueNow(AppSound.powerUp)];
    if (after.answered && !before.answered) {
      return [
        cueNow(
          after.timedOut
              ? AppSound.timeUp
              : after.youRight
              ? AppSound.correct
              : AppSound.wrong,
        ),
      ];
    }
    if (after.suggestion != before.suggestion) return [cueNow(AppSound.tap)];
    if (after.phase != SummitPhase.question) return const [];
    return tickCue(before.secondsLeft, after.secondsLeft);
  }

  /// The climb moved on: what the last answer did, then where it led.
  static List<GameSoundCue> _step(
    SummitClimbState before,
    SummitClimbState after,
  ) {
    // Climbing again from Base.
    if (after.drawn < before.drawn) return const [];
    if (before.phase == SummitPhase.camp) return [cueNow(AppSound.tap)];
    final climbed = after.step > before.step;
    final news = climbed
        ? AppSound.climb
        : switch (after.news) {
            SummitNews.youSlipped => AppSound.slip,
            SummitNews.pulledUp => AppSound.pullUp,
            SummitNews.ropeFrayed => AppSound.ropeFray,
            SummitNews.none ||
            SummitNews.climbed ||
            SummitNews.mateSlipped ||
            SummitNews.campReached => null,
          };
    final then = switch (after.phase) {
      SummitPhase.question =>
        after.news == SummitNews.mateSlipped
            ? [(sound: AppSound.slip, at: afterClimb)]
            : const <GameSoundCue>[],
      SummitPhase.camp => [(sound: AppSound.heal, at: afterClimb)],
      SummitPhase.summit => [(sound: AppSound.victory, at: afterClimb)],
      SummitPhase.snapped => [(sound: AppSound.defeat, at: afterFall)],
      SummitPhase.stormed => [
        (sound: AppSound.storm, at: Duration.zero),
        (sound: AppSound.defeat, at: afterFall),
      ],
    };
    return [if (news != null) cueNow(news), ...then];
  }
}
