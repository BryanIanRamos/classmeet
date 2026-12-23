import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import 'presentation/screens/add_exam_screen.dart';
import 'presentation/screens/deadlines_screen.dart';
import 'presentation/screens/exam_plan_screen.dart';
import 'presentation/screens/learning_progress_screen.dart';
import 'presentation/screens/study_planner_screen.dart';
import 'presentation/screens/topic_mastery_screen.dart';
import 'presentation/screens/weekly_recap_screen.dart';

/// The study planner and progress (v2 AP6–AP12), nested under `/home`
/// (Home's "View study plan"), each on the root navigator: none shows the
/// bottom nav.
final plannerRoutes = <RouteBase>[
  GoRoute(
    path: 'study-plan',
    parentNavigatorKey: rootNavigatorKey,
    builder: (_, _) => const StudyPlannerScreen(),
    routes: [
      GoRoute(
        path: 'add',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const AddExamScreen(),
      ),
      GoRoute(
        path: 'exam/:examId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) =>
            ExamPlanScreen(examId: state.pathParameters['examId']!),
      ),
    ],
  ),
  GoRoute(
    path: 'progress',
    parentNavigatorKey: rootNavigatorKey,
    builder: (_, _) => const LearningProgressScreen(),
    routes: [
      GoRoute(
        path: 'mastery/:subjectId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) =>
            TopicMasteryScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(
        path: 'recap',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const WeeklyRecapScreen(),
      ),
    ],
  ),
  GoRoute(
    path: 'deadlines',
    parentNavigatorKey: rootNavigatorKey,
    builder: (_, _) => const DeadlinesScreen(),
  ),
];
