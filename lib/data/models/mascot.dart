/// What a piece of the owl asks before the student can wear it (D-44). The
/// starter set is [OwlFree]; the rest are earned by studying. Never bought
/// with Talons: those are paid only and spent only on AI.
sealed class OwlUnlock {
  const OwlUnlock();

  /// Whether [progress] has earned it.
  bool isMetBy(OwlProgress progress);
}

/// In the starter set.
final class OwlFree extends OwlUnlock {
  const OwlFree();

  @override
  bool isMetBy(OwlProgress progress) => true;
}

/// Earned at [points] study points.
final class OwlPoints extends OwlUnlock {
  const OwlPoints(this.points);

  final int points;

  @override
  bool isMetBy(OwlProgress progress) => progress.studyPoints >= points;
}

/// Earned by a best streak of [days] days.
final class OwlStreak extends OwlUnlock {
  const OwlStreak(this.days);

  final int days;

  @override
  bool isMetBy(OwlProgress progress) => progress.bestStreakDays >= days;
}

/// Earned with the badge [badgeId] (`ProfileBadge.id`).
final class OwlBadge extends OwlUnlock {
  const OwlBadge(this.badgeId);

  final String badgeId;

  @override
  bool isMetBy(OwlProgress progress) => progress.badgeIds.contains(badgeId);
}

/// What the student has earned so far, which unlocks owl pieces.
final class OwlProgress {
  const OwlProgress({
    this.studyPoints = 0,
    this.bestStreakDays = 0,
    this.badgeIds = const {},
  });

  final int studyPoints;
  final int bestStreakDays;

  /// The badges earned (`ProfileBadge.id`).
  final Set<String> badgeIds;

  OwlProgress copyWith({
    int? studyPoints,
    int? bestStreakDays,
    Set<String>? badgeIds,
  }) => OwlProgress(
    studyPoints: studyPoints ?? this.studyPoints,
    bestStreakDays: bestStreakDays ?? this.bestStreakDays,
    badgeIds: badgeIds ?? this.badgeIds,
  );
}

/// A piece the student picks for the owl: one value of a slot.
abstract interface class OwlPiece {
  OwlUnlock get unlock;
}

/// The feather colours. The Rive file takes four shades of each; they live
/// with the art (`OwlArt`).
enum OwlFeathers implements OwlPiece {
  ocean(OwlFree()),
  forest(OwlFree()),
  rose(OwlFree()),
  berry(OwlPoints(200)),
  sunset(OwlStreak(7)),
  slate(OwlPoints(500)),
  midnight(OwlStreak(30)),
  gold(OwlBadge('badge-exam-ready'));

  const OwlFeathers(this.unlock);

  @override
  final OwlUnlock unlock;
}

/// The colour of the tie, bow tie, scarf, medal ribbon and beanie.
enum OwlAccent implements OwlPiece {
  ink(OwlFree()),
  ember(OwlFree()),
  sky(OwlFree()),
  sprout(OwlPoints(100)),
  violet(OwlStreak(14)),
  talon(OwlBadge('badge-helper'));

  const OwlAccent(this.unlock);

  @override
  final OwlUnlock unlock;
}

/// What the owl wears on its head. The index is the Rive file's `hat`.
enum OwlHat implements OwlPiece {
  none(OwlFree()),
  gradCap(OwlFree()),
  beanie(OwlFree()),
  crown(OwlStreak(30)),
  wizard(OwlPoints(500));

  const OwlHat(this.unlock);

  @override
  final OwlUnlock unlock;
}

/// The owl's glasses. The index is the Rive file's `glasses`.
enum OwlGlasses implements OwlPiece {
  none(OwlFree()),
  round(OwlFree()),
  square(OwlPoints(150)),
  starShades(OwlBadge('badge-mistake-fixer'));

  const OwlGlasses(this.unlock);

  @override
  final OwlUnlock unlock;
}

/// What the owl wears at its neck. The index is the Rive file's `neckwear`.
enum OwlNeckwear implements OwlPiece {
  none(OwlFree()),
  tie(OwlFree()),
  bowTie(OwlFree()),
  scarf(OwlStreak(7)),
  medal(OwlBadge('badge-comeback'));

  const OwlNeckwear(this.unlock);

  @override
  final OwlUnlock unlock;
}

/// How someone's owl looks (D-44). [OwlLook.starter] is the owl of the
/// app's art: blue, cap, round glasses and tie.
final class OwlLook {
  const OwlLook({
    this.feathers = OwlFeathers.ocean,
    this.accent = OwlAccent.ink,
    this.hat = OwlHat.gradCap,
    this.glasses = OwlGlasses.round,
    this.neckwear = OwlNeckwear.tie,
  });

  static const starter = OwlLook();

  final OwlFeathers feathers;
  final OwlAccent accent;
  final OwlHat hat;
  final OwlGlasses glasses;
  final OwlNeckwear neckwear;

  /// Every piece it wears.
  List<OwlPiece> get pieces => [feathers, accent, hat, glasses, neckwear];

  /// The first piece [progress] hasn't earned, or null when all are.
  OwlPiece? lockedFor(OwlProgress progress) {
    for (final piece in pieces) {
      if (!piece.unlock.isMetBy(progress)) return piece;
    }
    return null;
  }

  OwlLook copyWith({
    OwlFeathers? feathers,
    OwlAccent? accent,
    OwlHat? hat,
    OwlGlasses? glasses,
    OwlNeckwear? neckwear,
  }) => OwlLook(
    feathers: feathers ?? this.feathers,
    accent: accent ?? this.accent,
    hat: hat ?? this.hat,
    glasses: glasses ?? this.glasses,
    neckwear: neckwear ?? this.neckwear,
  );
}

/// A study vibe the student picks to describe themself (D-44).
enum StudyVibe {
  nightOwl,
  earlyBird,
  quizGrinder,
  noteTaker,
  teamPlayer,
  calmUnderPressure,
  flashcardFan,
  deepDiver,
}

/// A trait the app gives from how someone studies; nobody picks these.
enum StudyTrait {
  /// A best streak of a week or more.
  streakKeeper,

  /// Ten or more classmates helped by their materials.
  helper,

  /// Five or more reviewers or quizzes shared.
  sharer,

  /// Holds the Comeback badge.
  comebackKid,
}

/// Someone's owl and what it says about them (D-44): its [look], up to
/// [maxVibes] [vibes], a [motto], a [favouriteSubject], and the [traits]
/// the app gives.
final class Mascot {
  const Mascot({
    this.look = OwlLook.starter,
    this.vibes = const [],
    this.motto = '',
    this.favouriteSubject,
    this.traits = const [],
  });

  static const maxVibes = 3;
  static const maxMottoLength = 60;

  final OwlLook look;
  final List<StudyVibe> vibes;
  final String motto;

  /// A class title, e.g. "Data Structures"; null when none is picked.
  final String? favouriteSubject;

  /// Given by the app from activity; a save ignores them.
  final List<StudyTrait> traits;

  /// Whether nothing but the look is set.
  bool get saysNothing =>
      vibes.isEmpty &&
      motto.isEmpty &&
      favouriteSubject == null &&
      traits.isEmpty;

  Mascot copyWith({
    OwlLook? look,
    List<StudyVibe>? vibes,
    String? motto,
    String? Function()? favouriteSubject,
    List<StudyTrait>? traits,
  }) => Mascot(
    look: look ?? this.look,
    vibes: vibes ?? this.vibes,
    motto: motto ?? this.motto,
    favouriteSubject: favouriteSubject != null
        ? favouriteSubject()
        : this.favouriteSubject,
    traits: traits ?? this.traits,
  );
}
