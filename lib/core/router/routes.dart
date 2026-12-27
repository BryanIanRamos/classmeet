import 'package:flutter/widgets.dart';

/// The root navigator. Full-screen routes (detail flows without the bottom
/// nav) set it as their `parentNavigatorKey`, so they cover the tab shell.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Every app path, so screens navigate with `context.push(Routes.search)`
/// instead of string literals. Paths with parameters are functions.
///
/// The route tree itself lives in the features' `<feature>_routes.dart` files,
/// which use the matching relative segments; `test/core/router` checks that
/// every path here resolves to a screen.
abstract final class Routes {
  // Onboarding and auth (no shell).
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const signUp = '/signup';
  static const login = '/login';

  /// Log in after a new password was set (AP3): a notice says so.
  static const loginPasswordChanged = '/login?reset=done';
  static const forgotPassword = '/forgot-password';

  /// The email step of password recovery, filled with [email] (what Log in
  /// held).
  static String forgotPasswordFor(String email) => Uri(
    path: forgotPassword,
    queryParameters: email.isEmpty ? null : {'email': email},
  ).toString();

  /// The reset code sent to [email] (AP2).
  static String resetCode(String email) => Uri(
    path: '$forgotPassword/code',
    queryParameters: {'email': email},
  ).toString();

  /// A new password, with the token of a checked reset code (AP3).
  static String newPassword(String token) => Uri(
    path: '$forgotPassword/new',
    queryParameters: {'token': token},
  ).toString();
  static const carsuSignIn = '/auth/carsu';
  static const terms = '/legal/terms';
  static const privacy = '/legal/privacy';
  static const onboardingAcademic = '/onboarding/academic';
  static const onboardingSubjects = '/onboarding/subjects';
  static const onboardingPreferences = '/onboarding/preferences';
  static const onboardingRoutine = '/onboarding/routine';

  /// Privacy consent (AP4), the step after the study routine (99).
  static const onboardingConsent = '/onboarding/consent';

  // Home tab.
  static const home = '/home';
  static const notifications = '/home/notifications';
  static const search = '/home/search';
  static const joinClass = '/home/join';

  /// Scan class QR (CS1). "Try another class code" (CS2) is its state when a
  /// scanned code is unknown.
  static const joinClassScan = '/home/join/scan';

  /// The scanner as if it had just read [code], until the camera arrives
  /// (10.4): a known code opens the class preview (CF1), an unknown one shows
  /// CS2.
  static String joinClassScanned(String code) =>
      Uri(path: joinClassScan, queryParameters: {'code': code}).toString();

  /// "Is this your class?" (CF1): the class behind [code], before joining.
  static String joinClassPreview(String code) =>
      '/home/join/preview/${Uri.encodeComponent(code)}';

  /// "You're in" (CS3), after joining the class [classId].
  static String joinClassDone(String classId) => '/home/join/done/$classId';
  static const talonCredits = '/home/talons';
  static const rewardsHistory = '/home/talons/history';
  static const dailyQuiz = '/home/daily-quiz';
  static const weeklySurvey = '/home/survey';
  static const streak = '/home/streak';

  /// AP6 Study planner (Home's "View study plan").
  static const studyPlan = '/home/study-plan';

  /// AP7 Add exam or quiz.
  static const addExam = '/home/study-plan/add';

  /// AP8 Plan and reminders for one exam.
  static String examPlan(String examId) => '/home/study-plan/exam/$examId';

  /// AP9 Learning progress.
  static const learningProgress = '/home/progress';

  /// AP10 Topic mastery of one subject.
  static String topicMastery(String subjectId) =>
      '/home/progress/mastery/$subjectId';

  /// AP11 Weekly recap.
  static const weeklyRecap = '/home/progress/recap';

  /// AP12 Deadlines and projects.
  static const deadlines = '/home/deadlines';

  // Study tab.
  static const study = '/study';
  static const studyClasses = '/study?tab=classes';
  static const addReviewer = '/study/add';

  /// Write a reviewer (D-41), and edit the student's written reviewer from
  /// its reader.
  static const writeReviewer = '/study/write';
  static String editReviewer(String materialId) =>
      '/study/reader/$materialId/edit';

  static const downloads = '/study/downloads';
  static String course(String courseId) => '/study/course/$courseId';

  /// A class's page (CF2–CF6): Stream, Materials, Quizzes or People by
  /// [tab] (`ClassTab.name`; the stream when null).
  static String classPage(String classId, {String? tab}) =>
      '/study/class/$classId${tab == null ? '' : '?tab=$tab'}';

  /// An assigned class quiz before it starts (CF5).
  static String classQuiz(String classId, String classQuizId) =>
      '/study/class/$classId/quiz/$classQuizId';

  /// A board-exam review center (CF7), from My Classes' "Review centers".
  static String reviewCenter(String centerId) =>
      '/study/review-center/$centerId';

  /// What a review center's next mock exam covers ("View coverage", GAP-77).
  static String reviewCenterCoverage(String centerId) =>
      '${reviewCenter(centerId)}/coverage';

  /// One program of a review center (a Programs row, GAP-77).
  static String reviewProgram(String centerId, String programId) =>
      '${reviewCenter(centerId)}/program/$programId';
  static String reader(String materialId, {String? tab}) =>
      '/study/reader/$materialId${tab == null ? '' : '?tab=$tab'}';
  static String studyTool(String tool) => '/study/tool/$tool';

  /// One flashcard deck (CS6), from a flashcards material; the Flashcards
  /// tool (`studyTool('flashcards')`) studies the first deck.
  static String flashcards(String deckId) => '/study/flashcards/$deckId';

  /// The mind map view of a mind-map material (CS9).
  static String mindMap(String materialId) => '/study/mind-map/$materialId';

  /// "Your quizzes" (CS5): the Quizzes tool, where a generated quiz exits to.
  static const studyQuizzes = '/study/tool/quiz';

  /// "Quiz me" on the sentence [text] in the reader: starts the reader quiz
  /// (RQ1), whose question then replaces it.
  static String readerQuizMe(String materialId, {String? text}) => Uri(
    path: '/study/reader/$materialId/quiz-me',
    queryParameters: text == null || text.isEmpty ? null : {'text': text},
  ).toString();

  /// A reviewer's notes, kept with "Save to notes" in the explain sheet
  /// (GAP-30).
  static String readerNotes(String materialId) =>
      '/study/reader/$materialId/notes';

  /// The reviewer's summary (CS10): the reader's Summary tab opens it, and a
  /// `?tab=summary` link redirects here.
  static String readerSummary(String materialId) =>
      '/study/reader/$materialId/summary';

  /// The reviewer's worked example (CS11), from the reader's "Example".
  static String readerExample(String materialId) =>
      '/study/reader/$materialId/example';

  // Create (full-screen; the "+" sheet is an overlay in the shell).
  static const create = '/create';
  static const quizSource = '/create/quiz/source';
  static const quizCustomize = '/create/quiz/customize';
  static const quizPreview = '/create/quiz/preview';
  static const quizGenerating = '/create/quiz/generating';
  static String quizReady(String quizId) => '/create/quiz/ready/$quizId';

  /// "Review questions" (PP5): the generated quiz, between 117 and 118.
  static String quizReview(String quizId) => '/create/quiz/review/$quizId';

  /// "Not enough Talons" (CP11) for the quiz, over its preview (116); and
  /// for a paid AI tool, under its setup page (`/create/flashcards/short`).
  static const quizShort = '/create/quiz/short';
  static String talonsShort(String setupRoute) => '$setupRoute/short';

  /// The manual quiz editor (CP1), its preview (CP2) and the saved quiz
  /// (CP3); a question's page (D-41). [manualQuizEdit] edits the student's
  /// manual quiz; the `…Of` routes take its id, or null for a new quiz.
  static const manualQuiz = '/create/manual';
  static String manualQuizEdit(String quizId) => '/create/manual/edit/$quizId';
  static String manualQuizOf(String? quizId) =>
      quizId == null ? manualQuiz : manualQuizEdit(quizId);
  static String manualQuizPreviewOf(String? quizId) =>
      '${manualQuizOf(quizId)}/preview';

  /// The page of question [number] (1-based) of the builder.
  static String manualQuestion(int number, {String? quizId}) =>
      '${manualQuizOf(quizId)}/question/$number';

  /// "Create flashcards" (CP4) and the new deck's ready page (CP5).
  static const createFlashcards = '/create/flashcards';
  static String flashcardsReady(String deckId) =>
      '/create/flashcards/ready/$deckId';

  /// "Create visual summary" (CP6) and the reviewer's visual summary (CP7).
  static const createVisualSummary = '/create/visual';
  static String visualSummaryReady(String materialId) =>
      '/create/visual/ready/$materialId';

  /// "Step-by-step explanation" (CP8; its result is the reviewer's worked
  /// example, CS11) and "Create reading summary" (CP9; its summary, CS10).
  static const createExplain = '/create/explain';
  static const createReadingSummary = '/create/summary';
  static const manualQuizPreview = '/create/manual/preview';
  static String manualQuizSaved(String quizId) =>
      '/create/manual/saved/$quizId';

  // Play tab.
  static const play = '/play';
  static const mistakeBank = '/play/mistakes';

  /// A missed question on the Mistake Bank (127): no page for it is designed
  /// yet (GAP-32, ComingSoon). "Practice due mistakes" opens a run
  /// ([question]).
  static String mistakeQuestion(String questionId) =>
      '/play/mistakes/question/$questionId';

  /// A quiz battle lobby (CF13), from CF8 "Challenge" and a group's battles.
  static String battleLobby(String lobbyId) => '/play/battle/$lobbyId';

  /// A Streak Run on a quiz (PP6, results PP7), from its setup in the
  /// Streak Run mode.
  static String streakRun(String quizId) => '/play/streak-run/$quizId';

  /// A Streak Run race in the room [code] (D-37), once its host starts.
  static String streakRace(String code) => '/play/streak-race/$code';

  /// A Quiz Battle in the room [code] (D-37), once its host starts.
  static String quizBattleRoom(String code) => '/play/quiz-battle/$code';

  /// A Boss Fight on a quiz (D-31, no Figma frame), from its setup in the
  /// Boss Fight mode.
  /// A Boss Fight on [quizId] (D-31, D-32), at [level] (a BossFightLevel
  /// name, D-37; none: Normal).
  static String bossFight(String quizId, {String? level}) =>
      '/play/boss-fight/$quizId${level == null ? '' : '?level=$level'}';

  /// A Summit Climb on [quizId] (D-49), from its setup in the Summit Climb
  /// mode.
  static String summitClimb(String quizId) => '/play/summit-climb/$quizId';

  /// A Summit Climb in the room [code] (D-52), once its host starts.
  static String summitClimbRoom(String code) => '/play/summit-climb-room/$code';

  /// Debug only: the Summit Climb's mountain with buttons that play its
  /// moments (D-49), to tune the animation.
  static const summitClimbPreview = '/play/summit-climb-preview';

  /// Semester Rush on [quizId] (D-34); [query] holds the match setup
  /// (`length`, `classmates`).
  static String semesterRush(
    String quizId, [
    Map<String, String> query = const {},
  ]) => Uri(
    path: '/play/semester-rush/$quizId',
    queryParameters: query.isEmpty ? null : query,
  ).toString();

  /// A Semester Rush room (D-36): the host's from the quiz setup's "Create
  /// room", a guest's from a code or an invite. Its match is
  /// [semesterRush] with `room` in the query.
  static String rushRoom(String code) => '/play/rush-room/$code';

  /// The full leaderboard of a quiz (GAP-19), opening on the chip [scope]
  /// (a `LeaderboardScope` name) the results had chosen.
  static String leaderboard(String quizId, {String? scope}) => Uri(
    path: '/play/leaderboard/$quizId',
    queryParameters: scope == null ? null : {'scope': scope},
  ).toString();

  /// The quiz setup (123), opening in [mode] (a [GameMode] name) and, for
  /// a Standard game, in [format] (a [QuizFormat] name, D-37).
  static String quizSetup(String quizId, {String? mode, String? format}) {
    final query = [
      if (mode != null) 'mode=$mode',
      if (format != null) 'format=$format',
    ];
    return '/play/setup/$quizId${query.isEmpty ? '' : '?${query.join('&')}'}';
  }

  static String question(String attemptId) => '/play/run/$attemptId';

  /// Starts an assigned quiz (AQ1) and hands over to its first question:
  /// what "Start" on the quiz's details (CF5) opens.
  static String assignedQuiz(String quizId) => '/play/assigned/$quizId';

  /// Report on a comment of a class discussion (126, 128): the flow is not
  /// designed yet (GAP-19, ComingSoon).
  static String reportComment(String commentId) => '/play/report/$commentId';
  static String quizResults(String attemptId) => '/play/results/$attemptId';

  // Friends tab and profile.
  static const friends = '/friends';

  /// A Friends tab by its `tab` value: friends (CF8, the default), groups
  /// (CF11) or shared (CF10).
  static String friendsTab(String tab) =>
      Uri(path: friends, queryParameters: {'tab': tab}).toString();

  /// Add friend (CF9), from the Friends header action.
  static const addFriend = '/friends/add';

  /// The friend requests waiting for an answer (not drawn, GAP-68), from
  /// CF8's "Friend requests (2)".
  static const friendRequests = '/friends/requests';

  /// A shared quiz link's preview (CF15), by its code: what friends see
  /// when they open the link (in the app only, INC-53).
  static String sharedLink(String code) => '/friends/link/$code';

  /// Someone's profile (D-35), from the owner card on a shared link, a
  /// follow list or the reader's credit. The student's own is [profile].
  static String person(String personId) => '/friends/person/$personId';

  /// Who follows a person, and whom they follow (D-35).
  static String personFollowers(String personId) =>
      '/friends/person/$personId/followers';
  static String personFollowing(String personId) =>
      '/friends/person/$personId/following';

  /// How a quiz the student made is doing (CF16 "Quiz insights"), from the
  /// insights action on its setup page.
  static String quizInsights(String quizId) => '/friends/insights/$quizId';

  /// A study group's room (CF12), from CF11 "Your groups".
  static String groupRoom(String groupId) => '/friends/group/$groupId';

  /// A thread in a group's room (not drawn, GAP-70).
  static String groupThread(String groupId, String threadId) =>
      '/friends/group/$groupId/thread/$threadId';
  static const profile = '/profile';

  /// PP1 "Edit profile" and Settings → Account (GAP-72), and the badges'
  /// "View all" (GAP-73).
  static const editProfile = '/profile/edit';
  static const badges = '/profile/badges';

  /// "My owl" (D-44): the student dresses their owl mascot.
  static const mascot = '/profile/owl';

  /// The wallet (PP2), from Profile's "Wallet and credits", and Premium
  /// (PP3), from the wallet's "Go Premium".
  static const wallet = '/profile/wallet';
  static const premium = '/profile/premium';
  static const settings = '/profile/settings';

  /// A settings page PP4 lists but does not design (GAP-74): `account`,
  /// `language`, `notifications`, `accessibility`, `privacy` or `help`.
  static String settingsPage(String page) => '/profile/settings/$page';

  /// Paths that need the user to be signed in and onboarded (the tab shell
  /// and every detail flow). Onboarding, auth and `/dev` stay open.
  static const gatedPrefixes = [home, study, create, play, friends, profile];
}
