import '../../../data/models/create.dart';
import '../../../data/models/rush_room.dart';

export '../../../data/models/rush_room.dart' show RushLength, RushLevel;

/// The rules of Semester Rush, ClassMeet's own study board game (D-34).
/// Figma has no frame for it, so every number here is a first guess the
/// user may tune; they all live in this table.
abstract final class RushRules {
  /// Players in a match, the user included.
  static const minPlayers = RushRoom.minSeats;
  static const maxPlayers = RushRoom.maxSeats;

  /// Questions a quiz needs for a match.
  static const minQuestions = 12;

  /// What everyone starts with.
  static const startMerits = 5;

  /// Merits for passing or stopping on Enrollment.
  static const allowance = 3;

  /// Merits a right answer earns while studying along on someone else's
  /// turn.
  static const studyAlongMerits = 1;

  /// Exam Hall: questions asked, and Credits per right answer (doubled in
  /// Finals week).
  static const examQuestions = 2;
  static const examCredits = 1;

  /// Duel: questions both players answer, the Credits the winner takes
  /// (one more in Finals week, one more from the Bounty holder), and the
  /// Merits the bank pays instead when the loser has no Credit to take.
  static const duelQuestions = 3;
  static const duelCredits = 1;
  static const duelMeritsInstead = 5;

  /// Pop Quiz: seconds to answer, Merits for a right answer, and the bonus
  /// for the fastest right one.
  static const popQuizSeconds = 10;
  static const popQuizMerits = 2;
  static const popQuizFastestBonus = 2;

  /// Group Study: Credits each when both are right, Merits for a right
  /// answer otherwise.
  static const groupCredits = 1;
  static const groupMerits = 2;

  /// Ollie's Event cards.
  static const libraryHoursMerits = 3;
  static const lostNotesMerits = 3;
  static const fireDrillSteps = 2;
  static const extraCreditCredits = 1;
  static const scholarshipCredits = 1;

  /// Canteen: Merits for one Credit, and the most Credits bought per visit.
  static const creditPrice = 20;
  static const creditsPerVisit = 1;

  /// Items a player carries at most, and used per turn at most.
  static const itemSlots = 3;
  static const itemsPerTurn = 1;

  /// Merits a Trap takes from the rival who stops on it.
  static const trapMerits = 4;

  /// The Bounty is worn from this round on.
  static const bountyFromRound = 3;

  /// Help for last place starts on this round.
  static const helpFromRound = 2;

  /// Online, with other people at the table (D-36): seconds to choose (an
  /// item, then a difficulty), to pick a rival or a partner, and to shop
  /// at the Canteen, after which the match goes on with the default (no
  /// item and Medium; the computer's pick; leaving the Canteen). An
  /// answer, an event card and a turn's summary stay [pauseSeconds].
  static const chooseSeconds = 10;
  static const pickSeconds = 10;
  static const canteenSeconds = 15;
  static const pauseSeconds = 5;

  /// Own turns in a row a person may let run out before they are away and
  /// a computer at [standInLevel] plays for them until they are back.
  static const missedTurnsForAway = 2;
  static const standInLevel = RushLevel.sophomore;

  /// XP a match earns (outside the match), won or lost: per right answer,
  /// for finishing, and for 1st, 2nd and 3rd place. Every
  /// [xpPerStudyPoint] XP also earns a study point, as in Boss Fight.
  /// Never Talons (D-33).
  static const xpPerRight = 10;
  static const xpForFinishing = 30;
  static const xpForPlace = [50, 30, 15];
  static const xpPerStudyPoint = 10;
}

/// The difficulty a player picks for their turn's question: its question
/// type, die, timer and the Merits a right answer earns.
enum RushDifficulty {
  easy('Easy', QuestionType.trueOrFalse, 4, 15, 1),
  medium('Medium', QuestionType.multipleChoice, 6, 20, 2),
  hard('Hard', QuestionType.identification, 8, 30, 3);

  const RushDifficulty(
    this.label,
    this.mode,
    this.dieSides,
    this.seconds,
    this.merits,
  );

  final String label;

  /// How the question is asked (true or false, multiple choice, typed).
  final QuestionType mode;

  /// The die rolls 1 to [dieSides].
  final int dieSides;

  /// Seconds to answer; time out counts as wrong.
  final int seconds;

  /// Merits for a right answer.
  final int merits;
}

/// A space on the board.
enum RushSpace {
  enrollment('Enrollment', 'Passing or stopping here pays your allowance.'),
  study('Study', 'A quiet space. Nothing happens.'),
  examHall('Exam Hall', 'Answer 2 more questions. Each right one is a Credit.'),
  duel('Duel', 'Pick a rival. Win 3 questions to take a Credit.'),
  popQuiz('Pop Quiz', 'Everyone answers. The fastest right answer wins more.'),
  groupStudy('Group Study', 'Pick a partner. Both right: a Credit each.'),
  event("Ollie's Event", 'Draw an event card.'),
  shortcut('Shortcut', 'A hard question. Right: jump to the next Exam Hall.'),
  canteen('Canteen', 'Buy items, or a Credit for 20 Merits.');

  const RushSpace(this.label, this.description);

  final String label;
  final String description;
}

/// An item from the Canteen. A player uses at most one per turn; the
/// Shield works by itself when it is needed.
enum RushItem {
  notes('Notes', 4, 'Makes your question one step easier.'),
  shield('Shield', 4, 'Blocks your next loss of Merits or Credits.'),
  extraDie('Extra die', 6, 'Roll twice and move the total when right.'),
  trap('Trap', 6, 'Set it here. The next rival who stops pays you 4 Merits.'),
  swap('Swap', 10, 'Trade places with any player.');

  const RushItem(this.label, this.price, this.description);

  final String label;

  /// Merits at the Canteen.
  final int price;
  final String description;
}

/// A card of Ollie's Event.
enum RushEventCard {
  libraryHours('Library hours', 'You studied late. +3 Merits.'),
  lostNotes('Lost notes', 'You lost your notes. −3 Merits.'),
  fireDrill('Fire drill', 'Everyone goes back 2 spaces.'),
  extraCredit('Extra credit', 'Answer a hard question for a Credit.'),
  scholarship('Scholarship', 'Last place gets a Credit.'),
  freePeriod('Free period', 'Roll again and move, no question.');

  const RushEventCard(this.label, this.description);

  final String label;
  final String description;
}

/// A computer classmate's chance of a right answer at a difficulty (D-34;
/// [RushLevel.accuracy] is Medium's).
extension RushLevelAccuracy on RushLevel {
  /// The chance of a right answer at [difficulty], from 5 % to 95 %.
  double accuracyAt(RushDifficulty difficulty) => switch (difficulty) {
    RushDifficulty.easy => accuracy + 0.05,
    RushDifficulty.medium => accuracy,
    RushDifficulty.hard => accuracy - 0.10,
  }.clamp(0.05, 0.95);
}
