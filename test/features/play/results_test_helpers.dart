/// Shared helpers for the results (132) and ranking-privacy sheet (133) tests:
/// repositories whose calls can be counted, held and failed, a harness for the
/// controllers, and functions that open the screen on top of the signed-in app
/// or in a small router of its own.
library;

import 'dart:async';

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/data/models/profile.dart';
import 'package:classmeet/data/models/support.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/leaderboard_repository.dart';
import 'package:classmeet/data/repositories/profile_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/results_controller.dart';
import 'package:classmeet/features/play/presentation/screens/quiz_results_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../home/home_test_helpers.dart';

export 'package:classmeet/data/fakes/samples/quiz_samples.dart'
    show sampleQuizId;

export '../home/home_test_helpers.dart'
    show container, emptyConfig, errorConfig, location, router;

/// The smallest phone the app supports and the design's phone.
const resultsSizes = [Size(360, 640), Size(428, 926)];

/// The system font size the layouts are also checked at.
const largeText = 1.3;

/// What the stubs throw when a call is made to fail.
const stubFailure = RepositoryException('stub failure');

/// The design's attempt (on the sample quiz): 16/20 after a 12/20.
const designAttemptId = 'attempt-1';

/// The user's row of the design's leaderboard (rank 4, "Owl_4821").
final designYou = sampleLeaderboard.last;

/// The user's profile of the sample: username "Bryan", nickname "Owl_4821".
const designUser = sampleUser;

/// A finished attempt on the sample quiz with the given score.
Attempt finishedAttempt({
  String id = 'run',
  int correct = 16,
  int total = 20,
  int points = 8,
  int xp = 40,
  DateTime? startedAt,
}) => Attempt(
  id: id,
  quizId: sampleQuizId,
  startedAt: startedAt ?? DateTime(2026, 11, 20),
  finishedAt: DateTime(2026, 11, 20, 0, 7),
  correctCount: correct,
  total: total,
  studyPointsEarned: points,
  xpEarned: xp,
);

/// An attempt repository holding the attempt shown and the one before it, that
/// can be failed ([failFetch], [failPrevious]), held ([fetchGate]) and
/// counted ([fetches]).
class StubAttempts implements AttemptRepository {
  StubAttempts({Attempt? attempt, this.previous})
    : attempt = attempt ?? finishedAttempt();

  Attempt attempt;
  Attempt? previous;

  bool failFetch = false;
  bool failPrevious = false;
  Completer<void>? fetchGate;
  int fetches = 0;

  @override
  Future<Attempt> fetchAttempt(String attemptId) async {
    fetches++;
    await fetchGate?.future;
    if (failFetch) throw stubFailure;
    return attempt;
  }

  @override
  Future<Attempt?> fetchPreviousAttempt(String attemptId) async {
    if (failPrevious) throw stubFailure;
    return previous;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A leaderboard that answers with the sample rows (the design's four) for
/// every scope, unless a scope has rows of its own, and whose calls can be
/// counted, held and failed.
///
/// A `before` hook runs before its call is answered: a hook that waits for a
/// `Completer` holds the call, one that throws fails it. The call number counts
/// from 1. A call answers with the rows of the moment it was made, however
/// long its hook holds it, as a slow network would.
class StubLeaderboard implements LeaderboardRepository {
  StubLeaderboard({List<LeaderboardEntry>? rows})
    : rows = List.of(rows ?? sampleLeaderboard);

  /// What every scope answers with, unless [rowsByScope] has an entry; a test
  /// may change it between calls.
  List<LeaderboardEntry> rows;
  final rowsByScope = <LeaderboardScope, List<LeaderboardEntry>>{};

  Future<void> Function(int call, LeaderboardScope scope)? before;

  /// The scope each call was given, in call order.
  final scopes = <LeaderboardScope>[];

  /// The quiz each call was given, in call order.
  final quizzes = <String>[];

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    String quizId, {
    LeaderboardScope scope = LeaderboardScope.classScope,
    int? limit,
  }) async {
    scopes.add(scope);
    quizzes.add(quizId);
    final call = scopes.length;
    final answer = List.of(rowsByScope[scope] ?? rows);
    await before?.call(call, scope);
    return answer;
  }
}

/// A hook that fails the leaderboard calls whose numbers are in [calls] and
/// lets the others through.
Future<void> Function(int call, LeaderboardScope scope) failCalls(
  Set<int> calls,
) => (call, _) async {
  if (calls.contains(call)) throw stubFailure;
};

/// A hook that holds each leaderboard call that has a gate (by call number)
/// until the gate completes, or fails the call when it completes with an
/// error. The other calls go straight through.
Future<void> Function(int call, LeaderboardScope scope) holdCalls(
  Map<int, Completer<void>> gates,
) =>
    (call, _) => gates[call]?.future ?? Future<void>.value();

/// A profile repository with a saved ranking choice that can be counted, held
/// and failed.
class StubProfile implements ProfileRepository {
  StubProfile({this.visibility = RankingVisibility.nickname, this.user});

  /// The user fetched; the sample user by default.
  final UserProfile? user;

  /// The choice stored. A save changes it once it went through.
  RankingVisibility visibility;

  /// Every choice a save was asked to store, failed ones too.
  final attempts = <RankingVisibility>[];

  /// The choices stored, in order.
  final saved = <RankingVisibility>[];

  int profileFetches = 0;
  int visibilityFetches = 0;

  /// Runs before a call is answered (see [StubLeaderboard]); the save's gets
  /// its call number, from 1.
  Future<void> Function()? beforeFetchProfile;
  Future<void> Function()? beforeFetchVisibility;
  Future<void> Function(int call)? beforeSave;

  @override
  Future<UserProfile> fetchProfile() async {
    profileFetches++;
    await beforeFetchProfile?.call();
    return user ?? designUser;
  }

  @override
  Future<RankingVisibility> fetchRankingVisibility() async {
    visibilityFetches++;
    final answer = visibility;
    await beforeFetchVisibility?.call();
    return answer;
  }

  @override
  Future<void> saveRankingVisibility(RankingVisibility visibility) async {
    attempts.add(visibility);
    await beforeSave?.call(attempts.length);
    this.visibility = visibility;
    saved.add(visibility);
  }

  @override
  Future<ProfileSummary> fetchProfileSummary() async => const ProfileSummary();

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async => profile;

  @override
  Future<void> requestDataCopy() async {}

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<void> sendFeedback({
    required FeedbackTopic topic,
    required String message,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A save hook that fails the saves whose numbers are in [calls].
Future<void> Function(int call) failSaves(Set<int> calls) => (call) async {
  if (calls.contains(call)) throw stubFailure;
};

/// A container with the repositories given (the fakes of [config] for the
/// rest), closed with the test.
ProviderContainer newContainer({
  StubLeaderboard? leaderboard,
  StubProfile? profile,
  StubAttempts? attempts,
  FakeConfig config = FakeConfig.instant,
}) {
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      if (leaderboard != null)
        leaderboardRepositoryProvider.overrideWithValue(leaderboard),
      if (profile != null) profileRepositoryProvider.overrideWithValue(profile),
      if (attempts != null)
        attemptRepositoryProvider.overrideWithValue(attempts),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  return container;
}

/// The leaderboard controller of [sampleQuizId], listened to the way the screen
/// holds it (it is auto-disposed).
class LeaderboardHarness {
  LeaderboardHarness._(this.container, this.subscription, this.quizId);

  /// Opens the controller and lets the first load finish. To look at the
  /// section while it loads, hold a call of the stub's `before` hook.
  static Future<LeaderboardHarness> open({
    StubLeaderboard? leaderboard,
    FakeConfig config = FakeConfig.instant,
    String quizId = sampleQuizId,
    bool settle = true,
  }) async {
    final container = newContainer(leaderboard: leaderboard, config: config);
    final subscription = container.listen(
      resultsLeaderboardProvider(quizId),
      (_, _) {},
    );
    final harness = LeaderboardHarness._(container, subscription, quizId);
    if (settle) await pumpEventQueue();
    return harness;
  }

  final ProviderContainer container;
  final ProviderSubscription<ResultsLeaderboardState> subscription;
  final String quizId;

  ResultsLeaderboardController get controller =>
      container.read(resultsLeaderboardProvider(quizId).notifier);

  ResultsLeaderboardState get state => subscription.read();

  /// The controller is alive (it is auto-disposed once nothing listens).
  bool get exists => container.read(resultsLeaderboardProvider(quizId).exists);

  /// Stops listening, as leaving the screen does.
  void leave() => subscription.close();
}

/// The ranking-privacy controller of [sampleQuizId], listened to the way the
/// sheet holds it.
class PrivacyHarness {
  PrivacyHarness._(this.container, this.subscription, this.quizId);

  /// Opens the controller and lets the load finish.
  static Future<PrivacyHarness> open({
    StubProfile? profile,
    StubLeaderboard? leaderboard,
    FakeConfig config = FakeConfig.instant,
    String quizId = sampleQuizId,
    bool settle = true,
  }) async {
    final container = newContainer(
      profile: profile,
      leaderboard: leaderboard,
      config: config,
    );
    final subscription = container.listen(
      rankingPrivacyControllerProvider(quizId),
      (_, _) {},
    );
    final harness = PrivacyHarness._(container, subscription, quizId);
    if (settle) await pumpEventQueue();
    return harness;
  }

  final ProviderContainer container;
  final ProviderSubscription<AsyncValue<RankingPrivacyData>> subscription;
  final String quizId;

  RankingPrivacyController get controller =>
      container.read(rankingPrivacyControllerProvider(quizId).notifier);

  AsyncValue<RankingPrivacyData> get state => subscription.read();

  /// What the sheet shows; fails the test while it is loading or has failed.
  RankingPrivacyData get data => state.requireValue;

  /// The controller is alive (it is auto-disposed once nothing listens).
  bool get exists =>
      container.read(rankingPrivacyControllerProvider(quizId).exists);

  /// Stops listening, as dismissing the sheet does.
  void leave() => subscription.close();
}

/// Sets the system text scale for the rest of the test.
void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Sizes the view to [size] dp for the rest of the test: for layout and for
/// `MediaQuery` (`setSurfaceSize` alone leaves the `MediaQuery` size at the
/// default).
void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// Puts [child] at the top left of a page [width] wide, under the real theme,
/// as a screen lays a widget out: in a scrolling column, so it is as tall as it
/// is and not as tall as the screen.
Future<void> pumpResultsWidget(
  WidgetTester tester,
  Widget child, {
  double width = 396,
  double textScale = 1,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

/// The style of the one text [text] on screen.
TextStyle styleOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

/// Expects [style] to be [token] in size, line height, weight and family, in
/// [color].
void expectToken(TextStyle style, TextStyle token, Color color) {
  expect(style.fontSize, token.fontSize);
  expect(style.height, token.height);
  expect(style.fontWeight, token.fontWeight);
  expect(style.fontFamily, token.fontFamily);
  expect(style.color, color);
}

/// [finder]'s box relative to the top left of [of] (the widget under test).
Rect rectIn(WidgetTester tester, Finder of, Finder finder) {
  final origin = tester.getTopLeft(of);
  return tester.getRect(finder).shift(-origin);
}

/// Opens the signed-in app on Home and the results of [attemptId] over it,
/// with the fake data of [config] (the design's attempt by default).
Future<void> openResults(
  WidgetTester tester, {
  String attemptId = designAttemptId,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  StubLeaderboard? leaderboard,
  StubProfile? profile,
  StubAttempts? attempts,
  List<Override> overrides = const [],
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.quizResults(attemptId),
    overrides: [
      if (leaderboard != null)
        leaderboardRepositoryProvider.overrideWithValue(leaderboard),
      if (profile != null) profileRepositoryProvider.overrideWithValue(profile),
      if (attempts != null)
        attemptRepositoryProvider.overrideWithValue(attempts),
      ...overrides,
    ],
  );
}

/// Opens the signed-in app on Home, without waiting for the results, so a test
/// can look at them while they load: the loader never lets a settle end.
Future<void> openResultsLoading(
  WidgetTester tester, {
  required StubAttempts attempts,
  String attemptId = designAttemptId,
  Size size = const Size(428, 926),
  double textScale = 1,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await pumpHome(
    tester,
    size: size,
    overrides: [attemptRepositoryProvider.overrideWithValue(attempts)],
  );
  unawaited(router(tester).push(Routes.quizResults(attemptId)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// The results in a small router of their own, without the rest of the app (no
/// Home under them, so a layout test sees this screen only), with the pages
/// the buttons lead to: the Mistake Bank (text "mistakes"), the full
/// leaderboard ("leaderboard"), the Play tab ("play") and a start page
/// ("start").
///
/// With [deepLink] the results are the first and only page, so Back has nothing
/// to pop and goes to the Play tab. Without it they are pushed over the start
/// page. Serve the data from the fakes of [config], or the stubs. [settle]
/// false stops after a few frames, to look at a loader.
Future<GoRouter> openResultsInRouter(
  WidgetTester tester, {
  String attemptId = designAttemptId,
  bool deepLink = true,
  Size size = const Size(428, 926),
  double textScale = 1,
  FakeConfig config = FakeConfig.instant,
  StubLeaderboard? leaderboard,
  StubProfile? profile,
  StubAttempts? attempts,
  bool settle = true,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: deepLink ? Routes.quizResults(attemptId) : '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('start')),
      ),
      GoRoute(
        path: Routes.play,
        builder: (_, _) => const Scaffold(body: Text('play')),
      ),
      GoRoute(
        path: Routes.mistakeBank,
        builder: (_, _) => const Scaffold(body: Text('mistakes')),
      ),
      GoRoute(
        path: '/play/leaderboard/:quizId',
        builder: (_, _) => const Scaffold(body: Text('leaderboard')),
      ),
      GoRoute(
        path: '/play/results/:attemptId',
        builder: (_, state) =>
            QuizResultsScreen(attemptId: state.pathParameters['attemptId']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        if (leaderboard != null)
          leaderboardRepositoryProvider.overrideWithValue(leaderboard),
        if (profile != null)
          profileRepositoryProvider.overrideWithValue(profile),
        if (attempts != null)
          attemptRepositoryProvider.overrideWithValue(attempts),
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  if (!deepLink) {
    await tester.pumpAndSettle();
    unawaited(router.push(Routes.quizResults(attemptId)));
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return router;
}
