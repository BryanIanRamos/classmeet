import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import 'presentation/screens/add_friend_screen.dart';
import 'presentation/screens/friend_requests_screen.dart';
import 'presentation/screens/friends_screen.dart';
import 'presentation/screens/shared_link_screen.dart';

/// The Friends tab (v2 CF8–CF12, CF15): the tab root with its lists by `?tab=`,
/// and the full-screen flows on the root navigator (no bottom nav).
final friendsBranch = StatefulShellBranch(
  routes: [
    GoRoute(
      path: Routes.friends,
      builder: (_, state) =>
          FriendsScreen(tab: state.uri.queryParameters['tab']),
      routes: [
        GoRoute(
          path: 'add',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const AddFriendScreen(),
        ),
        GoRoute(
          path: 'requests',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, _) => const FriendRequestsScreen(),
        ),
        GoRoute(
          path: 'link/:code',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              SharedLinkScreen(code: state.pathParameters['code']!),
        ),
      ],
    ),
  ],
);
