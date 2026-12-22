/// Shared helpers for the Friends and sharing tests (CF8–CF16): a router with the
/// Friends routes and stubs for where they lead, a pinned clock and
/// scriptable repositories.
library;

import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_friends_repository.dart';
import 'package:classmeet/data/fakes/fake_group_repository.dart';
import 'package:classmeet/data/fakes/fake_people_repository.dart';
import 'package:classmeet/data/fakes/fake_sharing_repository.dart';
import 'package:classmeet/data/models/friends.dart';
import 'package:classmeet/data/models/groups.dart';
import 'package:classmeet/data/models/people.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/friends/presentation/screens/add_friend_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/creator_stats_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/follow_list_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/friend_requests_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/friends_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/group_room_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/group_thread_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/play/presentation/screens/battle_lobby_screen.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_setup_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../study/classes_test_helpers.dart';

/// A Thursday morning, like the planner's designs.
final friendsNow = DateTime(2026, 11, 26, 9, 41);

const _down = RepositoryException('friends down');

/// Friends whose list fails [failures] times and whose cheers, requests and
/// settings can fail.
class ScriptedFriends extends FakeFriendsRepository {
  ScriptedFriends({
    FakeConfig config = FakeConfig.instant,
    this.failures = 0,
    this.failCheers = false,
    this.failRequests = false,
    this.failAnswers = false,
  }) : super(config);

  int failures;
  bool failCheers;
  bool failRequests;
  bool failAnswers;

  @override
  Future<List<Friend>> fetchFriends() {
    if (failures > 0) {
      failures--;
      return Future.error(_down);
    }
    return super.fetchFriends();
  }

  @override
  Future<Friend> cheer(String friendId) =>
      failCheers ? Future.error(_down) : super.cheer(friendId);

  @override
  Future<PersonSuggestion> sendRequest(String personId) =>
      failRequests ? Future.error(_down) : super.sendRequest(personId);

  @override
  Future<Friend?> answerRequest(String requestId, {required bool accept}) =>
      failAnswers
      ? Future.error(_down)
      : super.answerRequest(requestId, accept: accept);
}

/// Groups whose list fails [failures] times and whose room fails
/// [roomFailures] times, whose lobby fails [lobbyFailures] times, and whose challenges and replies can fail.
class ScriptedGroups extends FakeGroupRepository {
  ScriptedGroups({
    FakeConfig config = FakeConfig.instant,
    this.failures = 0,
    this.roomFailures = 0,
    this.lobbyFailures = 0,
    this.failChallenges = false,
    this.failPosts = false,
  }) : super(config, clock: () => friendsNow);

  int failures;
  int roomFailures;
  int lobbyFailures;

  @override
  Future<BattleLobby> fetchBattleLobby(String lobbyId) {
    if (lobbyFailures > 0) {
      lobbyFailures--;
      return Future.error(_down);
    }
    return super.fetchBattleLobby(lobbyId);
  }

  bool failChallenges;
  bool failPosts;

  @override
  Future<List<StudyGroup>> fetchGroups() {
    if (failures > 0) {
      failures--;
      return Future.error(_down);
    }
    return super.fetchGroups();
  }

  @override
  Future<GroupRoom> fetchRoom(String groupId) {
    if (roomFailures > 0) {
      roomFailures--;
      return Future.error(_down);
    }
    return super.fetchRoom(groupId);
  }

  @override
  Future<GroupMessage> postMessage(
    String groupId,
    String threadId,
    String text,
  ) => failPosts
      ? Future.error(_down)
      : super.postMessage(groupId, threadId, text);

  @override
  Future<BattleLobby> challenge({
    required String friendId,
    required String friendName,
  }) => failChallenges
      ? Future.error(_down)
      : super.challenge(friendId: friendId, friendName: friendName);
}

/// Sharing whose shared list fails [failures] times and whose settings
/// can fail to load or to save.
class ScriptedSharing extends FakeSharingRepository {
  ScriptedSharing({
    FakeConfig config = FakeConfig.instant,
    this.failures = 0,
    this.failSettings = false,
    this.failSaves = false,
    this.failRanking = false,
  }) : super(config, clock: () => friendsNow);

  int failures;
  bool failSettings;
  bool failSaves;
  bool failRanking;

  @override
  Future<CreatorStats> setShowRanking(String quizId, {required bool show}) =>
      failRanking
      ? Future.error(_down)
      : super.setShowRanking(quizId, show: show);

  @override
  Future<List<SharedItem>> fetchSharedWithMe() {
    if (failures > 0) {
      failures--;
      return Future.error(_down);
    }
    return super.fetchSharedWithMe();
  }

  @override
  Future<ShareSettings> fetchShareSettings(String quizId) =>
      failSettings ? Future.error(_down) : super.fetchShareSettings(quizId);

  @override
  Future<ShareSettings> saveShareSettings(ShareSettings settings) =>
      failSaves ? Future.error(_down) : super.saveShareSettings(settings);
}

/// People whose profile fails [failures] times, whose lists fail
/// [listFailures] times and whose follows can fail.
class ScriptedPeople extends FakePeopleRepository {
  ScriptedPeople({
    FakeConfig config = FakeConfig.instant,
    this.failures = 0,
    this.listFailures = 0,
    this.failFollows = false,
  }) : super(config);

  int failures;
  int listFailures;
  bool failFollows;

  @override
  Future<List<PersonBrief>> fetchFollowers(String personId) {
    if (listFailures > 0) {
      listFailures--;
      return Future.error(_down);
    }
    return super.fetchFollowers(personId);
  }

  @override
  Future<List<PersonBrief>> fetchFollowing(String personId) {
    if (listFailures > 0) {
      listFailures--;
      return Future.error(_down);
    }
    return super.fetchFollowing(personId);
  }

  @override
  Future<PublicProfile> fetchPerson(String personId) {
    if (failures > 0) {
      failures--;
      return Future.error(_down);
    }
    return super.fetchPerson(personId);
  }

  @override
  Future<Set<String>> setFollowing(String personId, {required bool follow}) =>
      failFollows
      ? Future.error(_down)
      : super.setFollowing(personId, follow: follow);
}

/// Opens [open] over a Home stub (or starts on it with [deepLink]).
Future<GoRouter> pumpFriends(
  WidgetTester tester, {
  String open = Routes.friends,
  bool deepLink = true,
  ScriptedFriends? friends,
  ScriptedGroups? groups,
  ScriptedSharing? sharing,
  ScriptedPeople? people,
  bool realSetup = false,
  bool realLobby = false,
  bool realReader = false,
  bool realPerson = false,
  bool realLists = false,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  List<Override> overrides = const [],
  List<RouteBase> extraRoutes = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: deepLink ? open : Routes.home,
    routes: [
      GoRoute(path: Routes.home, builder: (_, _) => const RouteStub('home')),
      GoRoute(
        path: Routes.friends,
        builder: (_, state) =>
            FriendsScreen(tab: state.uri.queryParameters['tab']),
      ),
      GoRoute(
        path: Routes.addFriend,
        builder: (_, _) => const AddFriendScreen(),
      ),
      GoRoute(
        path: Routes.friendRequests,
        builder: (_, _) => const FriendRequestsScreen(),
      ),
      GoRoute(
        path: '/friends/link/:code',
        builder: (_, state) =>
            SharedLinkScreen(code: state.pathParameters['code']!),
      ),
      GoRoute(
        path: '/friends/person/:personId',
        builder: (_, state) => realPerson
            ? PersonProfileScreen(personId: state.pathParameters['personId']!)
            : RouteStub('person ${state.pathParameters['personId']}'),
      ),
      GoRoute(
        path: '/friends/person/:personId/:list',
        builder: (_, state) => realLists
            ? FollowListScreen(
                personId: state.pathParameters['personId']!,
                list: FollowList.values.byName(state.pathParameters['list']!),
              )
            : RouteStub(
                '${state.pathParameters['list']} of '
                '${state.pathParameters['personId']}',
              ),
      ),
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => const RouteStub('profile'),
      ),
      GoRoute(
        path: '/friends/group/:groupId',
        builder: (_, state) =>
            GroupRoomScreen(groupId: state.pathParameters['groupId']!),
      ),
      GoRoute(
        path: '/friends/group/:groupId/thread/:threadId',
        builder: (_, state) => GroupThreadScreen(
          groupId: state.pathParameters['groupId']!,
          threadId: state.pathParameters['threadId']!,
        ),
      ),
      GoRoute(
        path: '/play/setup/:quizId',
        builder: (_, state) => realSetup
            ? QuizSetupScreen(quizId: state.pathParameters['quizId']!)
            : RouteStub('setup ${state.pathParameters['quizId']}'),
      ),
      GoRoute(
        path: '/study/reader/:materialId',
        builder: (_, state) => realReader
            ? ReaderScreen(materialId: state.pathParameters['materialId']!)
            : RouteStub('reader ${state.pathParameters['materialId']}'),
      ),
      GoRoute(
        path: '/play/rush-room/:code',
        builder: (_, state) =>
            RouteStub('room ${state.pathParameters['code']}'),
      ),
      GoRoute(
        path: '/play/battle/:lobbyId',
        builder: (_, state) => realLobby
            ? BattleLobbyScreen(lobbyId: state.pathParameters['lobbyId']!)
            : RouteStub('battle ${state.pathParameters['lobbyId']}'),
      ),
      GoRoute(
        path: '/play/report/:commentId',
        builder: (_, state) =>
            RouteStub('report ${state.pathParameters['commentId']}'),
      ),
      GoRoute(
        path: '/friends/insights/:quizId',
        builder: (_, state) =>
            CreatorStatsScreen(quizId: state.pathParameters['quizId']!),
      ),
      GoRoute(
        path: '/friends/insights/:quizId/edit',
        builder: (_, state) =>
            RouteStub('edit ${state.pathParameters['quizId']}'),
      ),
      ...extraRoutes,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        clockProvider.overrideWithValue(() => friendsNow),
        friendsRepositoryProvider.overrideWithValue(
          friends ?? ScriptedFriends(config: config),
        ),
        groupRepositoryProvider.overrideWithValue(
          groups ?? ScriptedGroups(config: config),
        ),
        sharingRepositoryProvider.overrideWithValue(
          sharing ?? ScriptedSharing(config: config),
        ),
        peopleRepositoryProvider.overrideWithValue(
          people ?? ScriptedPeople(config: config),
        ),
        ...overrides,
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (!deepLink) {
    router.push<void>(open).ignore();
    await tester.pumpAndSettle();
  }
  return router;
}

/// The stub page named [name] is showing.
Finder stubOf(String name) => find.text('stub: $name');
