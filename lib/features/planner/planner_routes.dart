import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import 'presentation/screens/add_exam_screen.dart';
import 'presentation/screens/exam_plan_screen.dart';
import 'presentation/screens/study_planner_screen.dart';

/// The study planner (v2 AP6–AP8), nested under `/home` (Home's "View study
/// plan"), each on the root navigator: none shows the bottom nav.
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
];
