import '../../../../data/models/mascot.dart';

/// The words for the owl mascot (D-44): its pieces, what unlocks them, the
/// study vibes and the traits.
abstract final class OwlCopy {
  /// "Grad cap", "Ocean".
  static String pieceOf(OwlPiece piece) => switch (piece) {
    OwlFeathers.ocean => 'Ocean',
    OwlFeathers.forest => 'Forest',
    OwlFeathers.rose => 'Rose',
    OwlFeathers.berry => 'Berry',
    OwlFeathers.sunset => 'Sunset',
    OwlFeathers.slate => 'Slate',
    OwlFeathers.midnight => 'Midnight',
    OwlFeathers.gold => 'Gold',
    OwlAccent.ink => 'Ink',
    OwlAccent.ember => 'Ember',
    OwlAccent.sky => 'Sky',
    OwlAccent.sprout => 'Sprout',
    OwlAccent.violet => 'Violet',
    OwlAccent.talon => 'Talon gold',
    OwlHat.none => 'No hat',
    OwlHat.gradCap => 'Grad cap',
    OwlHat.beanie => 'Beanie',
    OwlHat.crown => 'Crown',
    OwlHat.wizard => 'Wizard hat',
    OwlGlasses.none => 'No glasses',
    OwlGlasses.round => 'Round',
    OwlGlasses.square => 'Square',
    OwlGlasses.starShades => 'Star shades',
    OwlNeckwear.none => 'Nothing',
    OwlNeckwear.tie => 'Tie',
    OwlNeckwear.bowTie => 'Bow tie',
    OwlNeckwear.scarf => 'Scarf',
    OwlNeckwear.medal => 'Medal',
    _ => '',
  };

  static const _badgeTitles = {
    'badge-comeback': 'Comeback',
    'badge-helper': 'Helper',
    'badge-exam-ready': 'Exam ready',
    'badge-mistake-fixer': 'Mistake fixer',
  };

  /// What earns it: "500 study points", "7-day streak", "Helper badge".
  static String unlockOf(OwlUnlock unlock) => switch (unlock) {
    OwlFree() => 'Free',
    OwlPoints(:final points) => '$points study points',
    OwlStreak(:final days) => '$days-day streak',
    OwlBadge(:final badgeId) => '${_badgeTitles[badgeId] ?? 'A'} badge',
  };

  /// "Crown · unlocks at a 30-day streak", for a locked piece's label.
  static String lockedOf(OwlPiece piece) =>
      '${pieceOf(piece)}, locked: ${unlockOf(piece.unlock)}';

  static String vibeOf(StudyVibe vibe) => switch (vibe) {
    StudyVibe.nightOwl => 'Night owl',
    StudyVibe.earlyBird => 'Early bird',
    StudyVibe.quizGrinder => 'Quiz grinder',
    StudyVibe.noteTaker => 'Note taker',
    StudyVibe.teamPlayer => 'Team player',
    StudyVibe.calmUnderPressure => 'Calm under pressure',
    StudyVibe.flashcardFan => 'Flashcard fan',
    StudyVibe.deepDiver => 'Deep diver',
  };

  static String traitOf(StudyTrait trait) => switch (trait) {
    StudyTrait.streakKeeper => 'Streak keeper',
    StudyTrait.helper => 'Helps classmates',
    StudyTrait.sharer => 'Shares reviewers',
    StudyTrait.comebackKid => 'Comeback kid',
  };
}
