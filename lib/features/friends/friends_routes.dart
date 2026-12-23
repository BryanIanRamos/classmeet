import 'package:go_router/go_router.dart';

import '../../core/router/coming_soon_route.dart';
import '../../core/router/routes.dart';
import 'presentation/screens/add_friend_screen.dart';
import 'presentation/screens/creator_stats_screen.dart';
import 'presentation/screens/follow_list_screen.dart';
import 'presentation/screens/friend_requests_screen.dart';
import 'presentation/screens/friends_screen.dart';
import 'presentation/screens/group_room_screen.dart';
import 'presentation/screens/group_thread_screen.dart';
import 'presentation/screens/person_profile_screen.dart';
import 'presentation/screens/shared_link_screen.dart';

/// The Friends tab (v2 CF8–CF12, CF15, CF16; people D-35): the tab root
/// with its lists by `?tab=`, and the full-screen flows on the root
/// navigator (no bottom nav).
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
        GoRoute(
          path: 'person/:personId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              PersonProfileScreen(personId: state.pathParameters['personId']!),
          routes: [
            for (final list in FollowList.values)
              GoRoute(
                path: list.name,
                parentNavigatorKey: rootNavigatorKey,
                builder: (_, state) => FollowListScreen(
                  personId: state.pathParameters['personId']!,
                  list: list,
                ),
              ),
          ],
        ),
        GoRoute(
          path: 'insights/:quizId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              CreatorStatsScreen(quizId: state.pathParameters['quizId']!),
          routes: [
            comingSoonRoute(
              'edit',
              title: CreatorStatsScreen.editLabel,
              gapId: 'GAP-57',
              parentNavigatorKey: rootNavigatorKey,
            ),
          ],
        ),
        GoRoute(
          path: 'group/:groupId',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              GroupRoomScreen(groupId: state.pathParameters['groupId']!),
          routes: [
            GoRoute(
              path: 'thread/:threadId',
              parentNavigatorKey: rootNavigatorKey,
              builder: (_, state) => GroupThreadScreen(
                groupId: state.pathParameters['groupId']!,
                threadId: state.pathParameters['threadId']!,
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);
