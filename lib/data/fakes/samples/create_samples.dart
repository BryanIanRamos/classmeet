import '../../models/create.dart';
import '../../models/quiz.dart';
import 'quiz_samples.dart';

/// 121 "Continue creating": one draft.
final List<Draft> sampleDrafts = [
  Draft(
    id: 'draft-1',
    title: 'Intro to Computing Quiz',
    tool: CreateTool.manualQuiz,
    updatedAt: DateTime(2026, 11, 22, 18),
  ),
];

/// Title of a generated quiz when the setup has none (115's prefill).
const sampleGeneratedTitle = 'Week 1: Computer Basics Quiz';

/// Class code of generated quizzes.
const sampleGeneratedClassCode = 'ITE13';

/// The "Week 1: Computer Basics" pool a generated quiz draws from.
List<Question> get weekOneQuestionPool =>
    sampleIntroComputingQuestions.take(12).toList();

/// The "Week 2: Number Systems" pool: the 10 questions of the sample
/// generated quiz (QS1, GQ), then RQ5's fill-in-the-blank.
List<Question> get weekTwoQuestionPool => [
  ...sampleNumberSystemsQuestions,
  sampleNumberSystemsBlank,
];

/// The pool a quiz generated from [sourceMaterialId] draws from: Week 2 has
/// its own; every other source uses Week 1's.
List<Question> questionPoolFor(String? sourceMaterialId) =>
    sourceMaterialId == 'week-2' ? weekTwoQuestionPool : weekOneQuestionPool;
