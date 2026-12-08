import 'package:go_router/go_router.dart';

import '../../core/router/coming_soon_route.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/feedback/coming_soon_screen.dart';
import 'presentation/screens/profile_screen.dart';
import 'presentation/screens/settings_screen.dart';

/// Profile (PP1) and settings (PP4), opened from the avatar. The pages they
/// link to without a design are placeholders (GAP-72 to GAP-74).
final profileRoutes = <RouteBase>[
  GoRoute(
    path: Routes.profile,
    builder: (_, _) => const ProfileScreen(),
    routes: [
      comingSoonRoute('edit', title: 'Edit profile', gapId: 'GAP-72'),
      comingSoonRoute('badges', title: 'Badges', gapId: 'GAP-73'),
      GoRoute(
        path: 'settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: ':page',
            builder: (_, state) => ComingSoonScreen(
              title: SettingsLink.titleOf(state.pathParameters['page']!),
              gapId: 'GAP-74',
            ),
          ),
        ],
      ),
    ],
  ),
];
