import '../../../../core/assets/app_sounds.dart';
import '../../application/game_sounds.dart';
import '../../application/semester_rush_controller.dart';
import '../../application/semester_rush_match.dart';

/// What Semester Rush sounds like.
abstract final class SemesterRushSounds {
  static const all = [
    AppSound.tap,
    AppSound.correct,
    AppSound.wrong,
    AppSound.tick,
    AppSound.timeUp,
    AppSound.guard,
    AppSound.cardPop,
    AppSound.powerUp,
    AppSound.dice,
    AppSound.hop,
    AppSound.shortcut,
    AppSound.yourTurn,
    AppSound.coin,
    AppSound.trap,
    AppSound.schoolBell,
    AppSound.victory,
    AppSound.defeat,
  ];

  /// What a move meets on its way or at its stop. The match notes these
  /// before the token walks; they are heard once it has landed.
  static const _onLanding = {
    RushNoteKind.allowance,
    RushNoteKind.trapSprung,
    RushNoteKind.shieldUsed,
  };

  /// The cues of [before] → [after]; tokens hop at [pace], or land at once
  /// without [animate].
  static List<GameSoundCue> cuesOf(
    RushState? before,
    RushState? after, {
    required RushPace pace,
    required bool animate,
  }) {
    if (before == null || after == null) return const [];
    if (after.phase == RushPhase.unplayable) return const [];
    if (after.phase == RushPhase.finished) {
      if (before.phase == RushPhase.finished) return const [];
      return [
        cueNow(
          after.match.rankOf(RushState.you) == 1
              ? AppSound.victory
              : AppSound.defeat,
        ),
      ];
    }
    final walk = after.walk;
    if (walk != null && walk.serial != before.walk?.serial) {
      return _walk(after.match, walk, pace, animate);
    }
    if (after.right != null && before.right == null) {
      return [
        cueNow(
          after.timedOut
              ? AppSound.timeUp
              : after.right!
              ? AppSound.correct
              : AppSound.wrong,
        ),
      ];
    }
    final heard = {
      for (final note in after.match.log.skip(before.match.log.length))
        ?_noteSound(note, moved: _moved(before.match, after.match)),
      if (after.rolls.isNotEmpty && before.rolls.isEmpty) AppSound.dice,
      if (after.phase != before.phase)
        ?switch (after.phase) {
          RushPhase.choosing => AppSound.yourTurn,
          RushPhase.event => AppSound.cardPop,
          RushPhase.picking || RushPhase.shopping => AppSound.tap,
          _ => null,
        },
    };
    if (heard.isNotEmpty) return [for (final sound in heard) cueNow(sound)];
    if (after.phase != RushPhase.answering) return const [];
    return tickCue(before.secondsLeft, after.secondsLeft);
  }

  /// The player whose turn it is moved, so a walk follows.
  static bool _moved(RushMatch before, RushMatch after) =>
      before.active.id == after.active.id &&
      before.active.position != after.active.position;

  static AppSound? _noteSound(RushNote note, {required bool moved}) {
    if (moved && _onLanding.contains(note.kind)) return null;
    final mine = note.playerId == RushState.you;
    return switch (note.kind) {
      RushNoteKind.itemUsed => AppSound.powerUp,
      RushNoteKind.shieldUsed => AppSound.guard,
      RushNoteKind.trapSprung => AppSound.trap,
      RushNoteKind.finalsWeek => AppSound.schoolBell,
      RushNoteKind.help => mine ? AppSound.powerUp : null,
      RushNoteKind.allowance ||
      RushNoteKind.bought ||
      RushNoteKind.boughtCredit ||
      RushNoteKind.duelWon ||
      RushNoteKind.examHall ||
      RushNoteKind.groupStudy ||
      RushNoteKind.popQuiz ||
      RushNoteKind.scholarship =>
        // A partner in Group Study earns too.
        note.amount > 0 &&
                (mine ||
                    (note.kind == RushNoteKind.groupStudy &&
                        note.otherId == RushState.you))
            ? AppSound.coin
            : null,
      RushNoteKind.moved ||
      RushNoteKind.trapSet ||
      RushNoteKind.swapped ||
      RushNoteKind.duelDraw ||
      RushNoteKind.event ||
      RushNoteKind.lostMerits => null,
    };
  }

  /// A hop on each space, or the Shortcut's jump; then what was there.
  static List<GameSoundCue> _walk(
    RushMatch match,
    RushWalk walk,
    RushPace pace,
    bool animate,
  ) {
    final time = animate ? pace.moveOf(walk) : Duration.zero;
    final landed = <AppSound>{};
    var i = match.log.length - 1;
    // A Shortcut's jump adds no note of its own.
    if (!walk.jumps && i >= 0 && match.log[i].kind == RushNoteKind.moved) i--;
    for (; i >= 0 && _onLanding.contains(match.log[i].kind); i--) {
      final sound = _noteSound(match.log[i], moved: false);
      if (sound != null) landed.add(sound);
    }
    return [
      if (walk.jumps)
        cueNow(AppSound.shortcut)
      else if (time == Duration.zero)
        cueNow(AppSound.hop)
      else
        for (var step = 1; step <= walk.steps; step++)
          (sound: AppSound.hop, at: time * (step / walk.steps)),
      for (final sound in landed) (sound: sound, at: time),
    ];
  }
}
