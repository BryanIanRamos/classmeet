import 'package:go_router/go_router.dart';

import '../../core/router/coming_soon_route.dart';
import '../../core/router/routes.dart';
import 'presentation/screens/daily_quiz_screen.dart';
import 'presentation/screens/home_dashboard_screen.dart';
import 'presentation/screens/join_class_preview_screen.dart';
import 'presentation/screens/join_class_screen.dart';
import 'presentation/screens/joined_class_screen.dart';
import 'presentation/screens/notifications_screen.dart';
import 'presentation/screens/scan_class_screen.dart';
import 'presentation/screens/search_screen.dart';
import 'presentation/screens/study_streak_screen.dart';
import 'presentation/screens/talon_credits_screen.dart';
import 'presentation/screens/talon_history_screen.dart';
import 'presentation/screens/weekly_survey_screen.dart';

/// The Home tab (8). Its details (11–16) are nested under `/home`, so a deep
/// link keeps Home underneath, but open on the root navigator: none of them
/// shows the bottom nav.
final homeBranch = StatefulShellBranch(
  routes: [
    GoRoute(
      path: Routes.home,
      builder: (_, _) => const HomeDashboardScreen(),
      routes: [
        GoRoute(
          path: 'notifications',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const NotificationsScreen(),
        ),
        GoRoute(
          path: 'search',
          parentNavigatorKey: rootNavigatorKey,
          // `?q=` pre-fills the query.
          builder: (_, state) =>
              SearchScreen(initialQuery: state.uri.queryParameters['q']),
        ),
        GoRoute(
          path: 'join',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const JoinClassScreen(),
          routes: [
            GoRoute(
              path: 'scan',
              parentNavigatorKey: rootNavigatorKey,
              // `?code=` stands in for a scan until the camera (10.4).
              builder: (_, state) => ScanClassScreen(
                scannedCode: state.uri.queryParameters['code'],
              ),
            ),
            GoRoute(
              path: 'preview/:code',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) =>
                  JoinClassPreviewScreen(code: state.pathParameters['code']!),
            ),
            GoRoute(
              path: 'done/:classId',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) =>
                  JoinedClassScreen(classId: state.pathParameters['classId']!),
            ),
          ],
        ),
        GoRoute(
          path: 'talons',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const TalonCreditsScreen(),
          routes: [
            GoRoute(
              path: 'history',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, _) => const TalonHistoryScreen(),
            ),
          ],
        ),
        GoRoute(
          path: 'daily-quiz',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const DailyQuizScreen(),
        ),
        GoRoute(
          path: 'survey',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const WeeklySurveyScreen(),
        ),
        GoRoute(
          path: 'streak',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const StudyStreakScreen(),
        ),
        comingSoonRoute(
          'study-plan',
          title: 'Study plan',
          gapId: 'GAP-09',
          parentNavigatorKey: rootNavigatorKey,
        ),
      ],
    ),
  ],
);
