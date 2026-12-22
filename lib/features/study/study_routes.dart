import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import 'presentation/screens/add_reviewer_screen.dart';
import 'presentation/screens/all_materials_screen.dart';
import 'presentation/screens/class_page_screen.dart';
import 'presentation/screens/class_quiz_screen.dart';
import 'presentation/screens/course_overview_screen.dart';
import 'presentation/screens/downloads_screen.dart';
import 'presentation/screens/flashcards_screen.dart';
import 'presentation/screens/mind_map_screen.dart';
import 'presentation/screens/reader_notes_screen.dart';
import 'presentation/screens/reader_quiz_start_screen.dart';
import 'presentation/screens/reader_screen.dart';
import 'presentation/screens/reader_summary_screen.dart';
import 'presentation/screens/review_center_screen.dart';
import 'presentation/screens/review_coverage_screen.dart';
import 'presentation/screens/review_program_screen.dart';
import 'presentation/screens/study_screen.dart';
import 'presentation/screens/worked_example_screen.dart';
import 'presentation/screens/write_reviewer_screen.dart';
import 'presentation/screens/your_materials_screen.dart';
import 'presentation/screens/your_quizzes_screen.dart';
import 'presentation/widgets/materials_format.dart';

/// The Study tab: My Materials and My Classes (92/93, `?tab=classes`).
/// Details (85–91) are nested under `/study` on the root navigator.
final studyBranch = StatefulShellBranch(
  routes: [
    GoRoute(
      path: Routes.study,
      builder: (_, state) => StudyScreen(tab: state.uri.queryParameters['tab']),
      routes: [
        GoRoute(
          path: 'add',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const AddReviewerScreen(),
        ),
        GoRoute(
          path: 'write',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const WriteReviewerScreen(),
        ),
        GoRoute(
          path: 'downloads',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const DownloadsScreen(),
        ),
        GoRoute(
          path: 'class/:classId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) => ClassPageScreen(
            classId: state.pathParameters['classId']!,
            tab: state.uri.queryParameters['tab'],
          ),
          routes: [
            GoRoute(
              path: 'quiz/:classQuizId',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => ClassQuizScreen(
                classId: state.pathParameters['classId']!,
                classQuizId: state.pathParameters['classQuizId']!,
              ),
            ),
          ],
        ),
        // CF7: a board-exam review center (INC-50).
        GoRoute(
          path: 'review-center/:centerId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              ReviewCenterScreen(centerId: state.pathParameters['centerId']!),
          routes: [
            GoRoute(
              path: 'coverage',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => ReviewCoverageScreen(
                centerId: state.pathParameters['centerId']!,
              ),
            ),
            GoRoute(
              path: 'program/:programId',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => ReviewProgramScreen(
                centerId: state.pathParameters['centerId']!,
                programId: state.pathParameters['programId']!,
              ),
            ),
          ],
        ),
        GoRoute(
          path: 'course/:courseId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              CourseOverviewScreen(courseId: state.pathParameters['courseId']!),
        ),
        GoRoute(
          path: 'reader/:materialId',
          parentNavigatorKey: rootNavigatorKey,
          // The Summary is a page of its own (CS10).
          redirect: (_, state) =>
              state.uri.queryParameters['tab'] == ReaderMode.summary.tab &&
                  state.matchedLocation == state.uri.path
              ? Routes.readerSummary(state.pathParameters['materialId']!)
              : null,
          builder: (_, state) => ReaderScreen(
            materialId: state.pathParameters['materialId']!,
            tab: state.uri.queryParameters['tab'],
          ),
          routes: [
            GoRoute(
              path: 'edit',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => WriteReviewerScreen(
                materialId: state.pathParameters['materialId'],
              ),
            ),
            GoRoute(
              path: 'quiz-me',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => ReaderQuizStartScreen(
                materialId: state.pathParameters['materialId']!,
                text: state.uri.queryParameters['text'] ?? '',
              ),
            ),
            GoRoute(
              path: 'notes',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => ReaderNotesScreen(
                materialId: state.pathParameters['materialId']!,
              ),
            ),
            GoRoute(
              path: 'summary',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => ReaderSummaryScreen(
                materialId: state.pathParameters['materialId']!,
              ),
            ),
            GoRoute(
              path: 'example',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => WorkedExampleScreen(
                materialId: state.pathParameters['materialId']!,
              ),
            ),
          ],
        ),
        // CS5 "Your quizzes" (the Quizzes tool). Listed before `tool/:tool`,
        // which would match it too.
        GoRoute(
          path: 'tool/quiz',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const YourQuizzesScreen(),
        ),
        // CS6 Flashcards: the tool studies the first deck. Listed before
        // `tool/:tool`, which would match it too.
        GoRoute(
          path: 'tool/flashcards',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const FlashcardsScreen(),
        ),
        GoRoute(
          path: 'flashcards/:deckId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              FlashcardsScreen(deckId: state.pathParameters['deckId']),
        ),
        // CS9: a mind-map material's branches.
        GoRoute(
          path: 'mind-map/:materialId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              MindMapScreen(materialId: state.pathParameters['materialId']!),
        ),
        // "View all" (`tool/all`, GAP-12), before `tool/:tool`.
        GoRoute(
          path: 'tool/$allToolsKey',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const AllMaterialsScreen(),
        ),
        // CS4 "Your reviewers" (`tool/reviewer`) and CS8 "Your mind maps"
        // (`tool/mindMap`). Every tool the app links to has a page; an unknown
        // key (a typed or stale link) lands on All materials instead.
        GoRoute(
          path: 'tool/:tool',
          parentNavigatorKey: rootNavigatorKey,
          redirect: (_, state) =>
              MaterialToolPage.ofTool(state.pathParameters['tool'] ?? '') ==
                  null
              ? Routes.studyTool(allToolsKey)
              : null,
          builder: (_, state) => YourMaterialsScreen(
            page: MaterialToolPage.ofTool(state.pathParameters['tool'] ?? '')!,
          ),
        ),
      ],
    ),
  ],
);
