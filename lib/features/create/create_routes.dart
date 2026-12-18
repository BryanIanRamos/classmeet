import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../data/models/create.dart';
import 'presentation/screens/ai_tool_setup_screen.dart';
import 'presentation/screens/create_screen.dart';
import 'presentation/screens/flashcards_ready_screen.dart';
import 'presentation/screens/manual_question_screen.dart';
import 'presentation/screens/manual_quiz_editor_screen.dart';
import 'presentation/screens/manual_quiz_preview_screen.dart';
import 'presentation/screens/manual_quiz_saved_screen.dart';
import 'presentation/screens/not_enough_talons_screen.dart';
import 'presentation/screens/quiz_customize_screen.dart';
import 'presentation/screens/quiz_generating_screen.dart';
import 'presentation/screens/quiz_preview_screen.dart';
import 'presentation/screens/quiz_ready_screen.dart';
import 'presentation/screens/quiz_review_screen.dart';
import 'presentation/screens/quiz_source_screen.dart';
import 'presentation/screens/visual_summary_ready_screen.dart';

/// The full Create screen (121), the quiz wizard (114–118), the manual
/// quiz (CP1–CP3) and the AI tools (CP4–CP9). Top-level, so
/// they cover the shell. The "+" sheet (119/120) is an overlay in the shell,
/// not a route (task 3.2).
final createRoutes = <RouteBase>[
  GoRoute(
    path: Routes.create,
    builder: (_, _) => const CreateScreen(),
    routes: [
      GoRoute(path: 'quiz/source', builder: (_, _) => const QuizSourceScreen()),
      GoRoute(
        path: 'quiz/customize',
        builder: (_, _) => const QuizCustomizeScreen(),
      ),
      GoRoute(
        path: 'quiz/preview',
        builder: (_, _) => const QuizPreviewScreen(),
      ),
      GoRoute(
        path: 'quiz/short',
        builder: (_, _) =>
            const NotEnoughTalonsScreen(tool: CreateTool.quizzes),
      ),
      GoRoute(
        path: 'quiz/generating',
        builder: (_, _) => const QuizGeneratingScreen(),
      ),
      GoRoute(
        path: 'quiz/review/:quizId',
        builder: (_, state) =>
            QuizReviewScreen(quizId: state.pathParameters['quizId']!),
      ),
      GoRoute(
        path: 'quiz/ready/:quizId',
        builder: (_, state) =>
            QuizReadyScreen(quizId: state.pathParameters['quizId']!),
      ),
      // Before `manual`, so the saved page is not stacked over the editor.
      GoRoute(
        path: 'manual/saved/:quizId',
        builder: (_, state) =>
            ManualQuizSavedScreen(quizId: state.pathParameters['quizId']!),
      ),
      // Before `manual`, so editing is not stacked over a new quiz's editor.
      GoRoute(
        path: 'manual/edit/:quizId',
        builder: (_, state) =>
            ManualQuizEditorScreen(quizId: state.pathParameters['quizId']),
        routes: _manualQuizPages(edit: true),
      ),
      GoRoute(
        path: 'manual',
        builder: (_, _) => const ManualQuizEditorScreen(),
        routes: _manualQuizPages(edit: false),
      ),
      GoRoute(
        path: 'flashcards',
        builder: (_, _) => const AiToolSetupScreen(
          tool: CreateTool.flashcards,
          copy: AiToolCopy.flashcards,
        ),
        routes: [
          GoRoute(
            path: 'ready/:deckId',
            builder: (_, state) =>
                FlashcardsReadyScreen(deckId: state.pathParameters['deckId']!),
          ),
          _shortRoute(CreateTool.flashcards),
        ],
      ),
      GoRoute(
        path: 'visual',
        builder: (_, _) => const AiToolSetupScreen(
          tool: CreateTool.visualSummaries,
          copy: AiToolCopy.visualSummary,
        ),
        routes: [
          GoRoute(
            path: 'ready/:materialId',
            builder: (_, state) => VisualSummaryReadyScreen(
              materialId: state.pathParameters['materialId']!,
            ),
          ),
          _shortRoute(CreateTool.visualSummaries),
        ],
      ),
      GoRoute(
        path: 'explain',
        builder: (_, _) => const AiToolSetupScreen(
          tool: CreateTool.stepByStep,
          copy: AiToolCopy.stepByStep,
        ),
        routes: [_shortRoute(CreateTool.stepByStep)],
      ),
      GoRoute(
        path: 'summary',
        builder: (_, _) => const AiToolSetupScreen(
          tool: CreateTool.readingSummaries,
          copy: AiToolCopy.readingSummary,
        ),
      ),
    ],
  ),
];

/// "Not enough Talons" (CP11) under a paid tool's setup page.
GoRoute _shortRoute(CreateTool tool) => GoRoute(
  path: 'short',
  builder: (_, _) => NotEnoughTalonsScreen(tool: tool),
);

/// The preview (CP2) and the question pages of the manual quiz builder,
/// under a new quiz's editor or, with [edit], an edited quiz's.
List<RouteBase> _manualQuizPages({required bool edit}) {
  String? quizId(GoRouterState state) =>
      edit ? state.pathParameters['quizId'] : null;
  return [
    GoRoute(
      path: 'preview',
      builder: (_, state) => ManualQuizPreviewScreen(quizId: quizId(state)),
    ),
    GoRoute(
      path: 'question/:number',
      builder: (_, state) => ManualQuestionScreen(
        quizId: quizId(state),
        number: int.tryParse(state.pathParameters['number']!) ?? 0,
      ),
    ),
  ];
}
