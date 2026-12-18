import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/routes.dart';
import '../theme/app_semantic_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/display/app_badge.dart';
import '../widgets/display/app_list_row.dart';
import '../widgets/display/section_header.dart';
import '../widgets/navigation/app_navbar_top.dart';
import 'frames.dart';

/// Debug-only catalog of every Figma frame (`/dev`): tap a row to open the
/// screen that shows it. Also links the token and widget galleries, the v2
/// frames a path opens, and the paths that still show "Coming soon".
class DevCatalog extends StatelessWidget {
  const DevCatalog({super.key});

  /// The v2 frames (Figma update of 2026-12-05) that a path opens, as
  /// (number, title, location). The other v2 frames are states of a run,
  /// reached by playing from these or from the frames above.
  static final v2Frames = <(String, String, String)>[
    ('AH1', 'School sign-in', Routes.carsuSignIn),
    ('CS5', 'Your quizzes (an AI quiz starts QS1)', Routes.studyQuizzes),
    ('RQ1', 'Reader quiz', Routes.readerQuizMe('week-1')),
    ('AQ1', 'Assigned quiz demo', Routes.assignedQuiz('ite13-quiz-4')),
    ('AH4', 'Talon history', Routes.rewardsHistory),
    ('SS1', 'Study Streak', Routes.streak),
    ('CS4', 'Your reviewers', Routes.studyTool('reviewer')),
    ('CS8', 'Your mind maps', Routes.studyTool('mindMap')),
    ('CS9', 'OSI Model Mind Map', Routes.mindMap('osi-model-mind-map')),
    ('CS10', 'Reviewer summary', Routes.readerSummary('week-1')),
    ('CS11', 'Worked example', Routes.readerExample('week-1')),
    ('CP1', 'Manual quiz editor (CP2 preview, CP3 saved)', Routes.manualQuiz),
    ('CP4', 'Create flashcards (CP5 once made)', Routes.createFlashcards),
    (
      'CP6',
      'Create visual summary (CP7 once made)',
      Routes.createVisualSummary,
    ),
    ('CP8', 'Step-by-step explanation (CS11 once made)', Routes.createExplain),
    (
      'CP9',
      'Create reading summary (CS10 once made)',
      Routes.createReadingSummary,
    ),
    ('PP5', 'Review questions', Routes.quizReview('intro-computing')),
    ('CS1', 'Scan class QR (Try sample code → CF1)', Routes.joinClassScan),
    ('CS2', 'Try another class code', Routes.joinClassScanned('NOPE-0000')),
    (
      'CF1',
      'Join class preview (Join class → CS3)',
      // The sample class's code (`joinableClassCode` in the fakes).
      Routes.joinClassPreview('ITE16-2026'),
    ),
    ('CF2', 'Class stream (tabs, Start quiz → CF5)', Routes.classPage('ite13')),
    (
      'CF3',
      'Class materials (search, Download → 90)',
      Routes.classPage('ite13', tab: 'materials'),
    ),
    (
      'CF4',
      'Class quizzes (chips, View details → CF5)',
      Routes.classPage('ite13', tab: 'quizzes'),
    ),
    (
      'CF6',
      'Class people (Add friend → Requested)',
      Routes.classPage('ite13', tab: 'people'),
    ),
    (
      'CF5',
      'Assigned quiz (Start quiz → AQ1)',
      Routes.classQuiz('ite13', 'ite13-quiz-4'),
    ),
    (
      'CF7',
      'Review center (Set reminder ↔ Reminder set; from My Classes)',
      Routes.reviewCenter('cpa-review-butuan'),
    ),
    (
      'AP6',
      'Study planner (week strip, today, + Add exam → AP7)',
      Routes.studyPlan,
    ),
    ('AP7', 'Add exam or quiz (Save and build my plan → AP8)', Routes.addExam),
    (
      'AP8',
      "Plan and reminders (DS midterm; Start today's session → 92)",
      Routes.examPlan('exam-ds-midterm'),
    ),
    (
      'AP9',
      'Learning progress (AP6 bar action; View all → AP10)',
      Routes.learningProgress,
    ),
    (
      'AP10',
      'Topic mastery (ITE 13; Review weak topics → CS4)',
      Routes.topicMastery('ite13'),
    ),
    (
      'AP11',
      'Weekly recap (Plan my week → AP6; Share copies)',
      Routes.weeklyRecap,
    ),
    (
      'AP12',
      'Deadlines and projects (tick tasks; Add deadline → AP7)',
      Routes.deadlines,
    ),
    (
      'CF8',
      'Friends tab (requests, studying now, Challenge / Cheer, invite)',
      Routes.friends,
    ),
    (
      'CF9',
      'Add friend (code, scan sheet, search, from your class)',
      Routes.addFriend,
    ),
    (
      'CF10',
      'Shared with me (kind chips; challenge → setup, reviewer → reader)',
      Routes.friendsTab('shared'),
    ),
    (
      'CF11',
      'Groups (Create group / Join with code sheets; rows → CF12)',
      Routes.friendsTab('groups'),
    ),
    (
      'CF12',
      'Group room (Threads / Files / Battles; thread page; New thread)',
      Routes.groupRoom('ite13-review-squad'),
    ),
    (
      'CF13',
      'Quiz battle lobby (Start → live battle coming soon; invite copies)',
      Routes.battleLobby('battle-ite13-midterms'),
    ),
    (
      'CF14',
      'Share quiz sheet (the share action on this quiz setup)',
      Routes.quizSetup('intro-computing'),
    ),
    (
      'CF15',
      'Shared link preview (Play now → setup; top players)',
      Routes.sharedLink('7HX2'),
    ),
    (
      'CF16',
      'Quiz insights (hardest → discussion; ranking toggle; Edit soon)',
      Routes.quizInsights('intro-computing'),
    ),
    (
      'CP11',
      'Not enough Talons (CP10 shows when a run fails)',
      Routes.quizShort,
    ),
    (
      'CS6',
      'Flashcards (tap to flip, swipe for the next card)',
      Routes.studyTool('flashcards'),
    ),
    (
      'PP1',
      'Profile (share copies; gear → settings; Edit and badges soon)',
      Routes.profile,
    ),
    (
      'PP2',
      'Wallet (quests earn study points; packs note; Go Premium)',
      Routes.wallet,
    ),
    (
      'PP3',
      'Premium (plan chips set the price; Upgrade shows a note)',
      Routes.premium,
    ),
    (
      'PP6',
      'Streak Run (lives, combo, clock, power-ups; PP7 results at the end)',
      Routes.streakRun('intro-computing'),
    ),
    (
      'PP7',
      'Streak Run results (lose 3 lives or answer all 20)',
      Routes.streakRun('intro-computing'),
    ),
    (
      'PP4',
      'Settings (downloads → Downloads; log out; other rows soon)',
      Routes.settings,
    ),
  ];

  /// The v2 frames that are states of a run or a flow, as (frames, how to
  /// reach them, where to start). With [v2Frames] and the registry they
  /// cover every v2 frame but CF7, which waits on the user (20.6, INC-50).
  static final v2RunStates = <(String, String, String)>[
    (
      'AH2–AH3',
      'School sign-in: welcome back, connection lost',
      Routes.carsuSignIn,
    ),
    ('AH5–AH7', 'Daily quiz answers (answer each question)', Routes.dailyQuiz),
    ('AH8', 'Weekly survey thanks (submit it)', Routes.weeklySurvey),
    ('AP1', 'Log in (signed out)', Routes.login),
    (
      'AP2–AP3',
      'Password recovery: email, new password',
      Routes.forgotPassword,
    ),
    (
      'AP4',
      'Privacy consent (after the study routine)',
      Routes.onboardingConsent,
    ),
    ('AP5', 'Study streak', Routes.streak),
    (
      'AQ2–AQ4',
      'Assigned quiz: question 2, review, submitted',
      Routes.assignedQuiz('ite13-quiz-4'),
    ),
    ('CP2–CP3', 'Manual quiz preview and saved', Routes.manualQuiz),
    ('CP5', 'Flashcards ready (make a deck)', Routes.createFlashcards),
    ('CP7', 'Visual summary ready (make one)', Routes.createVisualSummary),
    ('CP10', 'Generation interrupted (a failed run)', Routes.quizGenerating),
    (
      'CP12',
      'Mistake practice complete (practise from 127)',
      Routes.mistakeBank,
    ),
    (
      'CS3',
      "Join a class: you're in (Join class on CF1)",
      Routes.joinClassPreview('ITE16-2026'),
    ),
    (
      'CS7, FF1–FF2',
      'Flashcard answer side and the flips',
      Routes.studyTool('flashcards'),
    ),
    ('CS12', "Add reviewer: couldn't import the file", Routes.addReviewer),
    (
      'QS1, QF1–QF2, GQ1–GQ28',
      'Generated quiz: questions, right, wrong, results (an AI quiz)',
      Routes.studyQuizzes,
    ),
    (
      'QS2–QS3, QF3–QF4',
      'Quiz player: next and final question, Reviewer Quest answers',
      Routes.quizSetup('intro-computing', mode: 'reviewerQuest'),
    ),
    (
      'QS4, QF5–QF6',
      'Mistake practice: first question and answers',
      Routes.mistakeBank,
    ),
    (
      'RQ2–RQ6',
      'Reader quiz: right, wrong and each question format',
      Routes.readerQuizMe('week-1'),
    ),
  ];

  /// ClassMeet's own pages, with no Figma frame, as (title, location).
  static final extras = <(String, String)>[
    (
      'Boss Fight (D-32): the full path, 20 questions, hearts 3/4/5/8',
      Routes.bossFight('intro-computing'),
    ),
    (
      'Boss Fight: 10 questions, fewer hearts (2/2/2/4)',
      Routes.bossFight('number-systems'),
    ),
    (
      'Boss Fight: 2 questions, Fib Sprite skipped, fewest hearts',
      Routes.bossFight('ite13-quiz-4'),
    ),
    (
      'Boss Fight Hard (D-37): enemies have 1.5 hearts a question',
      Routes.bossFight('intro-computing', level: 'hard'),
    ),
    (
      'Boss Fight Easy (D-37): fewer hearts, questions asked once',
      Routes.bossFight('intro-computing', level: 'easy'),
    ),
    (
      'Play hub by quiz type (D-37), choose a quiz (D-39): the sheets',
      Routes.play,
    ),
    (
      'Standard in one question type (D-37): true or false only',
      Routes.quizSetup(
        'intro-computing',
        mode: 'standard',
        format: 'trueOrFalse',
      ),
    ),
    (
      'Streak Run race (D-37): create a race room from the quiz setup',
      Routes.quizSetup('intro-computing', mode: 'streakRun'),
    ),
    (
      'Quiz Battle (D-37, D-40): a one-on-one room, card stops between rounds',
      Routes.quizSetup('intro-computing', mode: 'quizBattle'),
    ),
    (
      'Semester Rush (D-34): quick match, 3 Sophomores',
      Routes.semesterRush('intro-computing'),
    ),
    (
      'Semester Rush: full match, 5 classmates of each level',
      Routes.semesterRush('intro-computing', const {
        'length': 'full',
        'classmates': 'freshman,sophomore,senior,sophomore,senior',
      }),
    ),
    (
      'Semester Rush: a quiz too small to play',
      Routes.semesterRush('ite13-quiz-4'),
    ),
    (
      'Semester Rush online (D-36): create a room from the quiz setup',
      Routes.quizSetup('intro-computing', mode: 'semesterRush'),
    ),
    (
      "Rooms with friends: Ara's invite and Join with a code (Play tab)",
      Routes.play,
    ),
    (
      "Semester Rush rooms: Joshua's room; join, get ready, he starts",
      Routes.rushRoom('QZ7M4'),
    ),
    (
      'Share and follow (D-35): share your reviewer from the reader',
      Routes.reader('data-structure-reviewer'),
    ),
    (
      'Share and follow: your reviewer link as friends see it',
      Routes.sharedLink('R4DS'),
    ),
    (
      'Share and follow: a reviewer link by Ara Matias, with Follow',
      Routes.sharedLink('R7DA'),
    ),
    (
      'Share and follow: Joshua Bete, not followed yet',
      Routes.person('joshua-bete'),
    ),
    (
      'Share and follow: whom Ara Matias follows, to follow them too',
      Routes.personFollowing('ara-matias'),
    ),
    (
      'Share and follow: a reviewer by someone else credits them',
      Routes.reader('data-structures-algorithms'),
    ),
    (
      'Quiz builder (D-41): a question page; any type, many questions',
      Routes.manualQuestion(1),
    ),
    ('Reviewer editor (D-41): write a reviewer by hand', Routes.writeReviewer),
  ];

  /// Paths that open a "Coming soon" screen because Figma has no frame yet.
  static final gapPaths = <String>[
    Routes.terms,
    Routes.privacy,
    Routes.addReviewerMore,
    Routes.studyTool('all'),
    Routes.readerNotes('week-1'),
    Routes.quizBattle,
    Routes.leaderboard,
    Routes.mistakeQuestion('sample'),
    Routes.reportComment('comment-1'),
    Routes.editQuiz('intro-computing'),
    Routes.editProfile,
    Routes.badges,
    Routes.settingsPage('account'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(
              title: 'Dev catalog',
              onBack: context.canPop() ? context.pop : null,
              showBottomBorder: true,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  const SectionHeader(title: 'Galleries'),
                  const _Link(title: 'Tokens', location: '/dev/tokens'),
                  const _Link(title: 'Widgets', location: '/dev/widgets'),
                  for (final section in DevSection.values) ...[
                    const SizedBox(height: AppSpacing.md),
                    SectionHeader(title: section.title),
                    for (final frame in devFrames.where(
                      (f) => f.section == section,
                    ))
                      _Link(
                        title: '${frame.number}  ${frame.title}',
                        location: frame.location,
                        state: frame.state,
                        sheet: frame.sheet,
                      ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(
                    title: 'v2 frames',
                    subtitle: 'Each opens its frame.',
                  ),
                  for (final (number, title, location) in v2Frames)
                    _Link(title: '$number  $title', location: location),
                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(
                    title: 'v2 run states',
                    subtitle: 'Start here and play to reach them.',
                  ),
                  for (final (frames, title, location) in v2RunStates)
                    _Link(title: '$frames  $title', location: location),
                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(
                    title: 'Extras',
                    subtitle: 'ClassMeet pages with no Figma frame.',
                  ),
                  for (final (title, location) in extras)
                    _Link(title: title, location: location),
                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(
                    title: 'Gaps',
                    subtitle: 'No Figma frame yet; these show Coming soon.',
                  ),
                  for (final path in gapPaths)
                    _Link(title: path, location: path),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    required this.title,
    required this.location,
    this.state,
    this.sheet,
  });

  final String title;
  final String location;
  final String? state;
  final String? sheet;

  @override
  Widget build(BuildContext context) {
    return AppListRow(
      style: AppListRowStyle.plain,
      title: title,
      subtitle: location == title ? null : location,
      trailing: state != null
          ? const AppBadge(label: 'state', tone: AppBadgeTone.info)
          : sheet != null
          ? const AppBadge(label: 'sheet', tone: AppBadgeTone.warning)
          : null,
      showChevron: true,
      showDivider: true,
      onTap: () => context.push(location),
    );
  }
}
