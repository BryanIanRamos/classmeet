/// Shared helpers for the Play hub (122) tests: open the signed-in app on the
/// Play tab with fake data, or the screen on its own, and repositories whose
/// calls a test can count, hold and fail.
library;

import 'dart:async';

import 'package:classmeet/app.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_quest_repository.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/fakes/samples/quest_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/login_reward.dart';
import 'package:classmeet/data/models/quest.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/models/streak.dart';
import 'package:classmeet/data/models/survey.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/models/wallet_offers.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/quest_repository.dart';
import 'package:classmeet/data/repositories/quiz_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/data/repositories/wallet_repository.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/home/application/home_providers.dart';
import 'package:classmeet/features/play/presentation/screens/play_hub_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';

export '../home/home_test_helpers.dart'
    show
        container,
        emptyConfig,
        errorConfig,
        evening,
        location,
        richLine,
        router;

/// The smallest phone the app supports and the design's phone.
const hubSizes = [Size(360, 640), Size(428, 926)];

/// The system font size the layouts are also checked at.
const largeText = 1.3;

/// What the stubs throw when a call is made to fail.
const stubFailure = RepositoryException('stub failure');

/// Sets the system text scale for the rest of the test.
void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Sizes the view to [size] dp for the rest of the test: for layout and for
/// `MediaQuery`.
void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
}

/// A quiz for the tests.
Quiz quiz(
  String id, {
  String? title,
  String classCode = 'ITE13',
  int questions = 20,
  int? best = 85,
  bool ai = false,
}) => Quiz(
  id: id,
  title: title ?? 'Quiz $id',
  classCode: classCode,
  questionCount: questions,
  difficulty: Difficulty.mixed,
  bestPercent: best,
  isAiGenerated: ai,
);

/// Opens the signed-in app on the Play tab at [size], with a pinned clock.
///
/// The app opens on Home and the test moves on at once. Home's quest cards
/// overflow at a large text size (`home_quest_card.dart`: a 48 tall column for
/// two lines), which is not what these tests look at, so Home gets no quests.
Future<void> pumpPlayHub(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
}) async {
  useSize(tester, size);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
        clockProvider.overrideWithValue(() => evening),
        questsProvider.overrideWith((ref) async => const <Quest>[]),
        ...overrides,
      ],
      retry: (_, _) => null,
      child: const ClassMeetApp(),
    ),
  );
  router(tester).go(Routes.play);
  await tester.pumpAndSettle();
}

/// The Play hub on its own, without the router and the shell: to look at its
/// loading state, which the app's other screens cannot share. Pass
/// `settle: false` to stop after a few frames (a pending load).
Future<void> pumpHubAlone(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  useSize(tester, size);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(config), ...overrides],
      retry: (_, _) => null,
      child: MaterialApp(theme: AppTheme.light, home: const PlayHubScreen()),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The scroll view of the hub.
final hubScroll = find.descendant(
  of: find.byType(PlayHubScreen),
  matching: find.byType(SingleChildScrollView),
);

/// Scrolls the hub until [finder] is on screen.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// The quizzes (the sample ones unless given), whose calls a test can count,
/// hold and fail. Unknown ids fail, as the fake's do.
class StubQuizzes implements QuizRepository {
  StubQuizzes({List<Quiz>? quizzes, this.continueQuiz})
    : quizzes = List.of(quizzes ?? [quiz('intro-computing')]);

  /// "My quizzes", newest first; a test may change it between calls.
  List<Quiz> quizzes;

  /// The banner's quiz; null for none.
  Quiz? continueQuiz;

  bool failList = false;
  bool failContinue = false;
  int listCalls = 0;
  int continueCalls = 0;

  /// While set, a list answers only when it completes.
  Completer<void>? listGate;

  @override
  Future<List<Quiz>> fetchQuizzes() async {
    listCalls++;
    final answer = List.of(quizzes);
    await listGate?.future;
    if (failList) throw stubFailure;
    return answer;
  }

  @override
  Future<Quiz?> fetchContinueQuiz() async {
    continueCalls++;
    if (failContinue) throw stubFailure;
    return continueQuiz;
  }

  @override
  Future<Quiz> fetchQuiz(String quizId) async {
    final known = [...quizzes, ?continueQuiz];
    return known.firstWhere(
      (q) => q.id == quizId,
      orElse: () => throw stubFailure,
    );
  }

  @override
  Future<List<Question>> fetchQuestions(String quizId) async => const [];
}

/// The balances (the design's 300 points and 24 talons unless given), whose
/// calls a test can count and fail. What the hub does not read comes from the
/// fake, so the screens around it keep working.
class StubWallet implements WalletRepository {
  StubWallet({this.wallet = const Wallet(talons: 24, studyPoints: 300)});

  final _fake = FakeWalletRepository(FakeConfig.instant);

  Wallet wallet;
  bool fail = false;
  int calls = 0;

  @override
  Future<Wallet> fetchWallet() async {
    calls++;
    if (fail) throw stubFailure;
    return wallet;
  }

  @override
  Future<RewardProgress> fetchRewardProgress() => _fake.fetchRewardProgress();

  @override
  Future<Streak> fetchStreak() => _fake.fetchStreak();

  @override
  Future<Wallet> spendTalons(int amount, {required String reason}) =>
      _fake.spendTalons(amount, reason: reason);

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) => _fake.earn(
    talons: talons,
    studyPoints: studyPoints,
    xp: xp,
    reason: reason,
  );

  @override
  Future<List<TalonEntry>> fetchTalonHistory() => _fake.fetchTalonHistory();

  @override
  Future<WalletOffers> fetchWalletOffers() => _fake.fetchWalletOffers();
}

/// The login-reward week (the design's day 3 of 7 unless given), whose calls
/// a test can count and fail. The rest comes from the fake.
class StubQuests implements QuestRepository {
  StubQuests({this.week = loginRewardWeek});

  final _fake = FakeQuestRepository(FakeConfig.instant);

  LoginRewardWeek week;
  bool fail = false;
  int calls = 0;

  @override
  Future<LoginRewardWeek> fetchLoginRewards() async {
    calls++;
    if (fail) throw stubFailure;
    return week;
  }

  @override
  Future<List<Quest>> fetchQuests() => _fake.fetchQuests();

  @override
  Future<Quest> claimQuest(String questId) => _fake.claimQuest(questId);

  @override
  Future<List<Question>> fetchDailyQuiz() => _fake.fetchDailyQuiz();

  @override
  Future<Quest> finishDailyQuiz() => _fake.finishDailyQuiz();

  @override
  Future<Survey> fetchWeeklySurvey() => _fake.fetchWeeklySurvey();

  @override
  Future<void> submitSurvey(String surveyId, Map<String, int> answers) =>
      _fake.submitSurvey(surveyId, answers);
}

/// The overrides that put the three stubs in place of the fakes.
List<Override> stubOverrides({
  StubQuizzes? quizzes,
  StubWallet? wallet,
  StubQuests? quests,
}) => [
  if (quizzes != null) quizRepositoryProvider.overrideWithValue(quizzes),
  if (wallet != null) walletRepositoryProvider.overrideWithValue(wallet),
  if (quests != null) questRepositoryProvider.overrideWithValue(quests),
];
