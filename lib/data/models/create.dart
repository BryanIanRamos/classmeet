import 'quiz.dart';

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
  manualQuiz('Manual quiz', "Create and test what you've learned", null, false),

  /// Write a reviewer by hand (D-41; no frame).
  manualReviewer(
    'Manual reviewer',
    'Write your own notes into a reviewer',
    null,
    false,
  );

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

/// What keeps a [ManualQuestion] from being playable, in the order the
/// editor asks for the fields (D-41). [message] is the editor's caption.
enum ManualQuestionIssue {
  noPrompt('Write the question'),
  noBlank('Mark the blank with ____'),
  noAnswer('Add the correct answer'),
  answerTooLong('Keep the answer to 40 characters'),
  noWrongChoice('Add a wrong choice');

  const ManualQuestionIssue(this.message);
  final String message;
}

/// A question as the student writes it in the manual quiz builder (D-41):
/// its [type], the [prompt], and the answer the type needs.
///
/// - Multiple choice: the correct [answer] and one to three [wrongChoices].
/// - True or false: the [prompt] is a statement, [isTrue] its answer.
/// - Identification: the [answer] is typed, so it stays short
///   ([maxTypedAnswerLength], as the games type it).
/// - Fill in the blank: the [prompt] marks the blank with underscores
///   ("Binary uses the digits 0 and ____.") and [answer] fills it.
///
/// [explanation] is optional; the player shows it after an answer. Fields
/// keep what was typed: [wrongChoices] holds the editor's three boxes, blank
/// ones included.
final class ManualQuestion {
  const ManualQuestion({
    this.type = QuestionType.multipleChoice,
    this.prompt = '',
    this.answer = '',
    this.wrongChoices = const [],
    this.isTrue = true,
    this.explanation = '',
    this.code = '',
    this.codeLanguage = '',
  });

  /// [question] as the builder edits it: the inverse of [toQuestion].
  factory ManualQuestion.fromQuestion(Question question) =>
      _fromQuestion(question).copyWith(
        code: question.code ?? '',
        codeLanguage: question.codeLanguage ?? '',
      );

  static ManualQuestion _fromQuestion(Question question) {
    final options = question.options;
    final correct = options.isEmpty
        ? 0
        : question.correctIndex.clamp(0, options.length - 1);
    final explanation = question.explanation ?? '';
    return switch (question.type) {
      QuestionType.multipleChoice => ManualQuestion(
        prompt: question.prompt,
        answer: options.isEmpty ? '' : options[correct],
        wrongChoices: [
          for (var i = 0; i < options.length; i++)
            if (i != correct) options[i],
        ],
        explanation: explanation,
      ),
      QuestionType.trueOrFalse => ManualQuestion(
        type: QuestionType.trueOrFalse,
        prompt: question.prompt,
        isTrue: correct == 0,
        explanation: explanation,
      ),
      QuestionType.identification ||
      QuestionType.fillInTheBlanks => ManualQuestion(
        type: question.type,
        prompt: question.prompt,
        answer: options.isEmpty ? '' : options[correct],
        explanation: explanation,
      ),
    };
  }

  final QuestionType type;
  final String prompt;
  final String answer;
  final List<String> wrongChoices;
  final bool isTrue;
  final String explanation;

  /// Code the question asks about (D-50), shown under its prompt; empty for
  /// none. Display only.
  final String code;

  /// The language name of [code] (`python`, `javascript`, `java`, `c`,
  /// `cpp`); empty for none.
  final String codeLanguage;

  /// A multiple-choice question has at most four choices (A–D, CP2).
  static const maxWrongChoices = 3;

  /// The longest typed answer, as the games accept it (Boss Fight's 40).
  static const maxTypedAnswerLength = 40;

  /// What a fill-in-the-blank prompt marks the blank with; two or more
  /// underscores count.
  static const blank = '____';
  static final _blankPattern = RegExp('_{2,}');

  /// The choices of a true or false question.
  static const trueLabel = 'True';
  static const falseLabel = 'False';

  /// The wrong choices as played: trimmed, blanks, repeats and the answer
  /// itself (case ignored) left out, at most [maxWrongChoices].
  List<String> get filledWrongChoices {
    final seen = {answer.trim().toLowerCase()};
    final choices = <String>[];
    for (final choice in wrongChoices) {
      final trimmed = choice.trim();
      if (trimmed.isEmpty || !seen.add(trimmed.toLowerCase())) continue;
      choices.add(trimmed);
      if (choices.length == maxWrongChoices) break;
    }
    return choices;
  }

  /// The first thing missing, or null when the question can be played.
  ManualQuestionIssue? get issue {
    if (prompt.trim().isEmpty) return ManualQuestionIssue.noPrompt;
    switch (type) {
      case QuestionType.trueOrFalse:
        return null;
      case QuestionType.fillInTheBlanks:
        if (!_blankPattern.hasMatch(prompt)) return ManualQuestionIssue.noBlank;
      case QuestionType.multipleChoice || QuestionType.identification:
        break;
    }
    final answer = this.answer.trim();
    if (answer.isEmpty) return ManualQuestionIssue.noAnswer;
    if (type == QuestionType.multipleChoice) {
      return filledWrongChoices.isEmpty
          ? ManualQuestionIssue.noWrongChoice
          : null;
    }
    return answer.length > maxTypedAnswerLength
        ? ManualQuestionIssue.answerTooLong
        : null;
  }

  bool get isComplete => issue == null;

  /// Nothing written yet: the builder drops such a question when the
  /// student leaves it.
  bool get isBlank =>
      prompt.trim().isEmpty &&
      answer.trim().isEmpty &&
      explanation.trim().isEmpty &&
      !hasCode &&
      wrongChoices.every((c) => c.trim().isEmpty);

  /// The choices as the question shows them. Multiple choice puts the
  /// answer at [correctIndex] among the wrong choices; true or false is
  /// "True", "False"; a typed question holds only its answer.
  List<String> get options => switch (type) {
    QuestionType.multipleChoice => [
      ...filledWrongChoices,
    ]..insert(correctIndex, answer.trim()),
    QuestionType.trueOrFalse => const [trueLabel, falseLabel],
    QuestionType.identification ||
    QuestionType.fillInTheBlanks => [answer.trim()],
  };

  /// Where the answer is among [options]. A multiple-choice answer goes at a
  /// place picked from the question's text: the same each time, but not
  /// always the same place across a quiz (D-41).
  int get correctIndex => switch (type) {
    QuestionType.multipleChoice => _placeOf(
      '${prompt.trim()}|${answer.trim()}',
      filledWrongChoices.length + 1,
    ),
    QuestionType.trueOrFalse => isTrue ? 0 : 1,
    QuestionType.identification || QuestionType.fillInTheBlanks => 0,
  };

  /// A stable place in 0..[count] for [text] (a 31-multiplier string hash).
  static int _placeOf(String text, int count) {
    var hash = 0;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash % count;
  }

  /// The question as the quiz [Question] [id] stores it.
  Question toQuestion(String id) {
    final explanation = this.explanation.trim();
    return Question(
      id: id,
      prompt: prompt.trim(),
      type: type,
      options: options,
      correctIndex: correctIndex,
      explanation: explanation.isEmpty ? null : explanation,
      code: hasCode ? code : null,
      codeLanguage: hasCode && codeLanguage.isNotEmpty ? codeLanguage : null,
    );
  }

  /// Whether the question has code to show.
  bool get hasCode => code.trim().isNotEmpty;

  ManualQuestion copyWith({
    QuestionType? type,
    String? prompt,
    String? answer,
    List<String>? wrongChoices,
    bool? isTrue,
    String? explanation,
    String? code,
    String? codeLanguage,
  }) => ManualQuestion(
    type: type ?? this.type,
    prompt: prompt ?? this.prompt,
    answer: answer ?? this.answer,
    wrongChoices: wrongChoices ?? this.wrongChoices,
    isTrue: isTrue ?? this.isTrue,
    explanation: explanation ?? this.explanation,
    code: code ?? this.code,
    codeLanguage: codeLanguage ?? this.codeLanguage,
  );
}

/// A manual quiz as the builder holds it (CP1, D-41): a title and its
/// questions, in order.
/// What a manual quiz needs before it can be previewed or saved (D-41).
enum ManualQuizDraftField {
  title,

  /// No question yet.
  questions,

  /// A question is not playable yet.
  unfinished,
}

final class ManualQuizDraft {
  const ManualQuizDraft({this.title = '', this.questions = const []});

  final String title;
  final List<ManualQuestion> questions;

  /// The most questions a manual quiz holds.
  static const maxQuestions = 50;

  /// What is still missing, in the order the page shows it.
  List<ManualQuizDraftField> get missing => [
    if (title.trim().isEmpty) ManualQuizDraftField.title,
    if (questions.isEmpty) ManualQuizDraftField.questions,
    if (questions.any((q) => !q.isComplete)) ManualQuizDraftField.unfinished,
  ];

  /// A title and at least one question, every one of them playable.
  bool get isComplete => missing.isEmpty;

  /// The question types the quiz asks in.
  Set<QuestionType> get types => {for (final q in questions) q.type};

  /// The questions as quiz [quizId] stores them: ids "quizId-q1", "quizId-q2", …
  List<Question> toQuestions(String quizId) => [
    for (final (i, q) in questions.indexed) q.toQuestion('$quizId-q${i + 1}'),
  ];

  ManualQuizDraft copyWith({String? title, List<ManualQuestion>? questions}) =>
      ManualQuizDraft(
        title: title ?? this.title,
        questions: questions ?? this.questions,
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
