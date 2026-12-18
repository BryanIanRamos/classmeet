import '../../../../core/router/routes.dart';
import '../../../../data/models/create.dart';

/// Where a [CreateTool] opens, from the Create sheet (119), the Create screen
/// (121) and a draft: Quizzes starts the quiz wizard (114), Manual quiz its
/// editor (CP1), Manual reviewer the reviewer editor (D-41), and each AI
/// tool its setup page (CP4, CP6, CP8, CP9).
String createToolRoute(CreateTool tool) => switch (tool) {
  CreateTool.quizzes => Routes.quizSource,
  CreateTool.manualQuiz => Routes.manualQuiz,
  CreateTool.manualReviewer => Routes.writeReviewer,
  CreateTool.flashcards => Routes.createFlashcards,
  CreateTool.visualSummaries => Routes.createVisualSummary,
  CreateTool.stepByStep => Routes.createExplain,
  CreateTool.readingSummaries => Routes.createReadingSummary,
};
