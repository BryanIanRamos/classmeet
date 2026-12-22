/// Shared by the router tests: open the whole app, go to a path, read where
/// it is, and every path the app has.
library;

import 'package:classmeet/app.dart';
import 'package:classmeet/core/router/app_router.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Pumps the app with the session starting at [status], on the fake data of
/// [config] (the app's default when null). Returns the container, so tests
/// can read the router and the session.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  SessionStatus status = SessionStatus.ready,
  FakeConfig? config,
}) async {
  final container = ProviderContainer(
    overrides: [
      initialSessionStatusProvider.overrideWithValue(status),
      if (config != null) fakeConfigProvider.overrideWithValue(config),
    ],
    // A failed load stays failed: no retry timers outlive a test.
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ClassMeetApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

GoRouter routerOf(ProviderContainer container) =>
    container.read(routerProvider);

String currentLocation(ProviderContainer container) =>
    routerOf(container).routerDelegate.currentConfiguration.uri.toString();

Future<void> goTo(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  routerOf(container).go(location);
  await tester.pumpAndSettle();
}

/// Paths whose page hands over to another at once, so the router ends
/// elsewhere: "Quiz me" starts the reader quiz, and an assigned quiz's start
/// its run, and the question replaces the page; generating with nothing to
/// generate goes back to Create.
final handOverPaths = {
  Routes.readerQuizMe('week-1'),
  Routes.assignedQuiz('ite13-quiz-4'),
  // With no quiz being drafted, generating goes back to Create.
  Routes.quizGenerating,
};

/// Every path the app links to, with sample parameters.
final allPaths = [
  Routes.splash,
  Routes.welcome,
  Routes.signUp,
  Routes.login,
  Routes.loginPasswordChanged,
  Routes.forgotPassword,
  Routes.forgotPasswordFor('ollie@example.com'),
  Routes.resetCode('ollie@example.com'),
  Routes.newPassword('reset-12345'),
  Routes.carsuSignIn,
  Routes.terms,
  Routes.privacy,
  Routes.onboardingAcademic,
  Routes.onboardingSubjects,
  Routes.onboardingPreferences,
  Routes.onboardingRoutine,
  Routes.onboardingConsent,
  Routes.home,
  Routes.notifications,
  Routes.search,
  Routes.joinClass,
  Routes.joinClassScan,
  // An unknown code: the scanner stays, showing CS2.
  Routes.joinClassScanned('NOPE-0000'),
  Routes.joinClassPreview('ITE16-2026'),
  Routes.joinClassDone('ite16'),
  Routes.talonCredits,
  Routes.rewardsHistory,
  Routes.dailyQuiz,
  Routes.weeklySurvey,
  Routes.streak,
  Routes.studyPlan,
  Routes.addExam,
  Routes.learningProgress,
  Routes.topicMastery('ite13'),
  Routes.weeklyRecap,
  Routes.deadlines,
  Routes.study,
  Routes.studyClasses,
  Routes.addReviewer,
  Routes.downloads,
  Routes.course('ite13'),
  Routes.reviewCenter('cpa-review-butuan'),
  Routes.reviewProgram('cpa-review-butuan', 'far'),
  Routes.reviewCenterCoverage('cpa-review-butuan'),
  Routes.reader('week-1'),
  Routes.reader('week-1', tab: 'listen'),
  Routes.readerQuizMe('week-1'),
  Routes.readerSummary('week-1'),
  Routes.readerExample('week-1'),
  Routes.readerNotes('week-1'),
  Routes.studyTool('flashcards'),
  Routes.flashcards('hardware-flashcards'),
  Routes.mindMap('osi-model-mind-map'),
  Routes.studyQuizzes,
  Routes.create,
  Routes.quizSource,
  Routes.quizCustomize,
  Routes.quizPreview,
  Routes.quizShort,
  Routes.quizReview('intro-computing'),
  Routes.quizReady('intro-computing'),
  Routes.manualQuiz,
  Routes.manualQuizPreview,
  Routes.manualQuestion(1),
  Routes.manualQuizSaved('intro-computing'),
  Routes.createFlashcards,
  Routes.flashcardsReady('hardware-flashcards'),
  Routes.talonsShort(Routes.createFlashcards),
  Routes.createVisualSummary,
  Routes.visualSummaryReady('week-1'),
  Routes.createExplain,
  Routes.createReadingSummary,
  Routes.play,
  Routes.mistakeBank,
  Routes.mistakeQuestion('sample'),
  Routes.quizBattle,
  Routes.leaderboard('intro-computing'),
  Routes.leaderboard('intro-computing', scope: 'link'),
  Routes.quizSetup('intro-computing'),
  // The seeded runs are finished, and the question route of a finished run
  // replaces itself with the results; a run the fakes do not know stays on
  // its route (the question screen's error state).
  Routes.question('attempt-unknown'),
  Routes.assignedQuiz('ite13-quiz-4'),
  Routes.quizResults('attempt-1'),
  Routes.reportComment('comment-1'),
  Routes.friends,
  Routes.addFriend,
  Routes.friendRequests,
  Routes.friendsTab('shared'),
  Routes.sharedLink('7HX2'),
  Routes.sharedLink('R7DA'),
  Routes.person('ara-matias'),
  Routes.personFollowers('ara-matias'),
  Routes.personFollowing('ara-matias'),
  Routes.reader('data-structures-algorithms'),
  Routes.friendsTab('groups'),
  Routes.groupRoom('ite13-review-squad'),
  Routes.groupThread('ite13-review-squad', 'thread-week3-slides'),
  Routes.quizInsights('intro-computing'),
  Routes.manualQuizEdit('intro-computing'),
  Routes.battleLobby('battle-ite13-midterms'),
  Routes.streakRun('intro-computing'),
  Routes.bossFight('intro-computing'),
  Routes.rushRoom('QZ7M4'),
  Routes.classPage('ite13'),
  Routes.classPage('ite13', tab: 'materials'),
  Routes.classPage('ite13', tab: 'quizzes'),
  Routes.classPage('ite13', tab: 'people'),
  Routes.classQuiz('ite13', 'ite13-quiz-4'),
  Routes.examPlan('exam-ds-midterm'),
  Routes.studyTool('reviewer'),
  Routes.studyTool('mindMap'),
  Routes.quizGenerating,
  Routes.quizSetup('intro-computing', mode: 'reviewerQuest'),
  Routes.profile,
  Routes.editProfile,
  Routes.badges,
  Routes.wallet,
  Routes.premium,
  Routes.settings,
  for (final page in [
    'language',
    'notifications',
    'accessibility',
    'privacy',
    'help',
  ])
    Routes.settingsPage(page),
];
