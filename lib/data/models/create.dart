/// A tool in the Create sheet and screen (119, 121). Only quizzes is designed.
enum CreateTool {
  quizzes('Quizzes', 'Test your knowledge as you go', 2, true),
  flashcards('Flashcards', 'Review key terms and concepts', 1, false),
  visualSummaries(
    'Visual summaries',
    'Learn with diagrams and mind maps',
    1,
    false,
  ),
  stepByStep(
    'Step-by-step explanations',
    'Break down difficult topics',
    1,
    false,
  ),
  readingSummaries(
    'Reading summaries',
    'Review the key points quickly',
    null,
    false,
  ),
  manualQuiz('Manual quiz', "Create and test what you've learned", null, false);

  const CreateTool(this.label, this.caption, this.talonCost, this.isDesigned);
  final String label;
  final String caption;

  /// Talon cost; null means free.
  final int? talonCost;
  final bool isDesigned;
}

/// Quiz difficulty (115).
enum Difficulty {
  easy('Easy'),
  mixed('Mixed'),
  hard('Hard');

  const Difficulty(this.label);
  final String label;
}

/// Question type (115, 123).
enum QuestionType {
  multipleChoice('Multiple choice'),
  trueOrFalse('True or false'),
  fillInTheBlanks('Fill-in-the-Blanks'),
  identification('Identification');

  const QuestionType(this.label);
  final String label;
}

/// What the manual quiz editor (CP1) holds: a title and one multiple-choice
/// question, written by the user (CP1 edits one question, INC-48).
final class ManualQuizDraft {
  const ManualQuizDraft({
    this.title = '',
    this.prompt = '',
    this.correctAnswer = '',
    this.otherOptions = const [],
  });

  final String title;
  final String prompt;
  final String correctAnswer;

  /// The wrong choices ("Monitor · Printer · Speaker"), at most
  /// [maxOtherOptions].
  final List<String> otherOptions;

  /// A question has at most four choices (A–D, CP2).
  static const maxOtherOptions = 3;

  /// Everything a playable question needs is written.
  bool get isComplete =>
      title.trim().isNotEmpty &&
      prompt.trim().isNotEmpty &&
      correctAnswer.trim().isNotEmpty &&
      otherOptions.isNotEmpty;

  /// Where the correct answer goes among the choices: the middle, rounded
  /// down the list ("C. Keyboard" of four, CP2). Provisional (INC-79).
  int get correctIndex => (otherOptions.length + 1) ~/ 2;

  /// The choices as the question shows them, the correct answer at
  /// [correctIndex].
  List<String> get options =>
      [...otherOptions]..insert(correctIndex, correctAnswer.trim());

  ManualQuizDraft copyWith({
    String? title,
    String? prompt,
    String? correctAnswer,
    List<String>? otherOptions,
  }) => ManualQuizDraft(
    title: title ?? this.title,
    prompt: prompt ?? this.prompt,
    correctAnswer: correctAnswer ?? this.correctAnswer,
    otherOptions: otherOptions ?? this.otherOptions,
  );
}

/// An unfinished item under "Continue creating" (121).
final class Draft {
  const Draft({
    required this.id,
    required this.title,
    required this.tool,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final CreateTool tool;
  final DateTime updatedAt;

  Draft copyWith({
    String? id,
    String? title,
    CreateTool? tool,
    DateTime? updatedAt,
  }) => Draft(
    id: id ?? this.id,
    title: title ?? this.title,
    tool: tool ?? this.tool,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// The quiz creation form across the three steps (114, 115, 116).
final class QuizSetup {
  const QuizSetup({
    this.sourceMaterialId,
    this.title = '',
    this.questionCount = 10,
    this.difficulty = Difficulty.mixed,
    this.questionTypes = const {
      QuestionType.multipleChoice,
      QuestionType.fillInTheBlanks,
    },
    this.showExplanations = true,
    this.shuffle = true,
  });

  /// Choices offered for the number of questions.
  static const questionCountChoices = [5, 10, 15, 20];

  final String? sourceMaterialId;
  final String title;
  final int questionCount;
  final Difficulty difficulty;
  final Set<QuestionType> questionTypes;
  final bool showExplanations;
  final bool shuffle;

  QuizSetup copyWith({
    String? sourceMaterialId,
    String? title,
    int? questionCount,
    Difficulty? difficulty,
    Set<QuestionType>? questionTypes,
    bool? showExplanations,
    bool? shuffle,
  }) => QuizSetup(
    sourceMaterialId: sourceMaterialId ?? this.sourceMaterialId,
    title: title ?? this.title,
    questionCount: questionCount ?? this.questionCount,
    difficulty: difficulty ?? this.difficulty,
    questionTypes: questionTypes ?? this.questionTypes,
    showExplanations: showExplanations ?? this.showExplanations,
    shuffle: shuffle ?? this.shuffle,
  );
}

/// Stage of the generating screen (117).
enum GenerationStage {
  reading('Reading your material', 'Reviewing your material'),
  creating('Creating questions', 'Building a balanced practice quiz'),
  checking('Checking answers', 'Preparing answers and explanations'),
  saving('Saving your quiz', 'Adding it to your study materials'),
  done('Done', ''),
  failed('Failed', '');

  const GenerationStage(this.title, this.caption);
  final String title;

  /// Step caption. The design's reading caption is "Reviewing" plus the material title,
  /// so the UI should substitute the title for [reading].
  final String caption;
}

/// A quiz generation in progress (117).
final class GenerationJob {
  const GenerationJob({
    required this.id,
    this.setup,
    this.quizId,
    this.stage = GenerationStage.reading,
    this.done = 0,
    this.total = 0,
  });

  final String id;
  final QuizSetup? setup;
  final String? quizId;
  final GenerationStage stage;
  final int done;
  final int total;

  /// Progress, 0..1 (0 when total is 0).
  double get fraction => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);

  GenerationJob copyWith({
    String? id,
    QuizSetup? setup,
    String? quizId,
    GenerationStage? stage,
    int? done,
    int? total,
  }) => GenerationJob(
    id: id ?? this.id,
    setup: setup ?? this.setup,
    quizId: quizId ?? this.quizId,
    stage: stage ?? this.stage,
    done: done ?? this.done,
    total: total ?? this.total,
  );
}
