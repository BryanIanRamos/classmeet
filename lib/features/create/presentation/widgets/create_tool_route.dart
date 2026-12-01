import '../../../../core/router/routes.dart';
import '../../../../data/models/create.dart';

/// Where a [CreateTool] opens, from the Create sheet (119), the Create screen
/// (121) and a draft: Quizzes starts the quiz wizard (114); every other tool
/// has no design yet and opens its "coming soon" page (GAP-14).
String createToolRoute(CreateTool tool) => tool == CreateTool.quizzes
    ? Routes.quizSource
    : Routes.createTool(tool.name);
