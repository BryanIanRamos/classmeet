import '../../../../core/router/routes.dart';
import '../../../../data/models/create.dart';

/// Where a [CreateTool] opens, from the Create sheet (119), the Create screen
/// (121) and a draft: Quizzes starts the quiz wizard (114), Manual quiz its
/// editor (CP1), Flashcards and Visual summaries their setup (CP4, CP6);
/// every other tool opens its
/// "coming soon" page until its v2 screens are built (GAP-14).
String createToolRoute(CreateTool tool) => switch (tool) {
  CreateTool.quizzes => Routes.quizSource,
  CreateTool.manualQuiz => Routes.manualQuiz,
  CreateTool.flashcards => Routes.createFlashcards,
  CreateTool.visualSummaries => Routes.createVisualSummary,
  _ => Routes.createTool(tool.name),
};
