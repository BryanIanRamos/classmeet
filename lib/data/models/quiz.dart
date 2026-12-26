import 'create.dart';

/// A playable quiz (118, 122, 123).
final class Quiz {
  const Quiz({
    required this.id,
    required this.title,
    required this.classCode,
    required this.questionCount,
    required this.difficulty,
    this.types = const {},
    this.bestPercent,
    this.isAiGenerated = false,
    this.isManual = false,
  });

  final String id;
  final String title;

  /// e.g. "ITE13".
  final String classCode;
  final int questionCount;
  final Difficulty difficulty;
  final Set<QuestionType> types;
  final int? bestPercent;
  final bool isAiGenerated;

  /// Written by the user in the manual quiz editor (CP1); its [classCode] is
  /// empty.
  final bool isManual;

  Quiz copyWith({
    String? id,
    String? title,
    String? classCode,
    int? questionCount,
    Difficulty? difficulty,
    Set<QuestionType>? types,
    int? bestPercent,
    bool? isAiGenerated,
    bool? isManual,
  }) => Quiz(
    id: id ?? this.id,
    title: title ?? this.title,
    classCode: classCode ?? this.classCode,
    questionCount: questionCount ?? this.questionCount,
    difficulty: difficulty ?? this.difficulty,
    types: types ?? this.types,
    bestPercent: bestPercent ?? this.bestPercent,
    isAiGenerated: isAiGenerated ?? this.isAiGenerated,
    isManual: isManual ?? this.isManual,
  );
}

/// A question (15, 124, 125, 126).
final class Question {
  const Question({
    required this.id,
    required this.prompt,
    this.category,
    this.type = QuestionType.multipleChoice,
    this.options = const [],
    required this.correctIndex,
    this.explanation,
    this.sourceLabel,
    this.topic,
    this.claim,
    this.pattern,
    this.code,
    this.codeLanguage,
  });

  final String id;
  final String prompt;

  /// e.g. "Science & Society" (15).
  final String? category;
  final QuestionType type;
  final List<String> options;
  final int correctIndex;
  final String? explanation;

  /// e.g. "Based on your Week 1: Computer Basics Reviewer".
  final String? sourceLabel;

  /// What the answer is about, the heading of the daily quiz's answer page,
  /// e.g. "Data Privacy Act of 2012" (AH5).
  final String? topic;

  /// On a question turned into a true or false one for a run (D-37): the
  /// answer it asks about ("Is this the answer?"). Null on a question as
  /// written.
  final String? claim;

  /// On a question turned into a fill-in one for a run (D-37): the answer
  /// with some letters hidden ("K_y_o_r_"). Null on a question as written.
  final String? pattern;

  /// Code the question asks about (D-50), shown under the prompt as a code
  /// block, e.g. "What does this print?". Display only: nothing runs it.
  /// Null on a question without code.
  final String? code;

  /// The language of [code], as a name such as `python`, `javascript`,
  /// `java`, `c` or `cpp`; unknown or null shows it without colours.
  final String? codeLanguage;

  Question copyWith({
    String? id,
    String? prompt,
    String? category,
    QuestionType? type,
    List<String>? options,
    int? correctIndex,
    String? explanation,
    String? sourceLabel,
    String? topic,
    String? claim,
    String? pattern,
    String? code,
    String? codeLanguage,
  }) => Question(
    id: id ?? this.id,
    prompt: prompt ?? this.prompt,
    category: category ?? this.category,
    type: type ?? this.type,
    options: options ?? this.options,
    correctIndex: correctIndex ?? this.correctIndex,
    explanation: explanation ?? this.explanation,
    sourceLabel: sourceLabel ?? this.sourceLabel,
    topic: topic ?? this.topic,
    claim: claim ?? this.claim,
    pattern: pattern ?? this.pattern,
    code: code ?? this.code,
    codeLanguage: codeLanguage ?? this.codeLanguage,
  );
}

/// The question type a Standard game asks in (D-37), chosen on the Play hub
/// or the quiz setup. Each question is turned into the type where it can be;
/// [all] asks each one in a type it allows, in a shuffled order.
enum QuizFormat {
  trueOrFalse('True or false'),
  multipleChoice('Multiple choice'),
  identification('Identification'),
  all('All (shuffled)');

  const QuizFormat(this.label);
  final String label;
}

/// Game mode cards and rows (122, 123). Quiz Battle has no frame (GAP-15)
/// and is played as a one-on-one boss fight (D-37); Boss Fight (D-31, D-32),
/// Semester Rush (D-34) and Summit Climb (D-49) are ClassMeet's own.
enum GameMode {
  standard(
    'Standard',
    'Learn at your pace',
    'Practice with explanations after every answer',
    true,
  ),
  streakRun(
    'Streak Run',
    'Keep the combo alive',
    'Race friends or run solo',
    true,
  ),
  reviewerQuest(
    'Reviewer Quest',
    'Adventure mode',
    'Clear challenges and reach the chapter boss',
    true,
  ),
  quizBattle(
    'Quiz Battle',
    'Challenge friends',
    'A one-on-one boss fight',
    true,
  ),

  /// ClassMeet's own mode, with no Figma frame (D-31): it is playable, so
  /// it counts as designed.
  bossFight(
    'Boss Fight',
    'Beat enemies, then the boss',
    'Beat an enemy for each question type, then the boss. Spells help',
    true,
  ),

  /// ClassMeet's own board game (D-34): online with friends in a room
  /// (D-36), or for practice against computer classmates.
  semesterRush(
    'Semester Rush',
    'Board game for 2 to 6',
    'Race around campus with classmates. Most Credits wins',
    true,
  ),

  /// ClassMeet's own co-op climb (D-49): you and two computer classmates
  /// on one rope, helping each other up a mountain before a storm.
  summitClimb(
    'Summit Climb',
    'Climb as a rope team',
    'Help two classmates up the mountain before the storm. Nobody climbs alone',
    true,
  );

  const GameMode(this.label, this.caption, this.longCaption, this.isDesigned);
  final String label;

  /// Where the mode sits on the Play hub and the setup (D-37).
  GameGroup get group => switch (this) {
    standard => GameGroup.classic,
    bossFight || reviewerQuest => GameGroup.solo,
    streakRun || quizBattle || semesterRush || summitClimb => GameGroup.friends,
  };

  /// Short caption on the hub card (122).
  final String caption;

  /// Long caption on the setup row (123).
  final String longCaption;
  final bool isDesigned;
}

/// The Play hub's quiz types (D-37): Classic (Standard), and the game modes
/// alone (Solo Quiz Game) or with friends (With Friends Quiz Game).
enum GameGroup {
  classic('Classic'),
  solo('Solo'),
  friends('With friends');

  const GameGroup(this.label);

  /// The heading of the group's modes on the quiz setup.
  final String label;

  /// The group's modes, in the order the hub's sheet and the setup list
  /// them.
  List<GameMode> get modes => switch (this) {
    classic => const [GameMode.standard],
    solo => const [GameMode.bossFight, GameMode.reviewerQuest],
    friends => const [
      GameMode.streakRun,
      GameMode.quizBattle,
      GameMode.semesterRush,
      GameMode.summitClimb,
    ],
  };
}

/// Toggles under "Game settings" (123).
final class GameSettings {
  const GameSettings({
    this.askBeforeReveal = true,
    this.showComments = true,
    this.timed = false,
  });

  final bool askBeforeReveal;
  final bool showComments;
  final bool timed;

  GameSettings copyWith({
    bool? askBeforeReveal,
    bool? showComments,
    bool? timed,
  }) => GameSettings(
    askBeforeReveal: askBeforeReveal ?? this.askBeforeReveal,
    showComments: showComments ?? this.showComments,
    timed: timed ?? this.timed,
  );
}
