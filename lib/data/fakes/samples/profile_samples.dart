import '../../models/leaderboard.dart';
import '../../models/onboarding_prefs.dart';
import '../../models/profile.dart';

/// The owl picture of frames 8 and 12 (`AppImages.avatar`; a test checks
/// the path is registered).
const sampleOwlAvatar = 'assets/images/common/avatar.webp';

/// The signed-in student (frames 8, 93), with the owl picture of frame 8.
/// Email is a placeholder, never real.
const sampleUser = UserProfile(
  id: 'user-bryan',
  username: 'Bryan',
  email: 'student@example.com',
  nickname: 'Owl_4821',
  avatarAsset: sampleOwlAvatar,
  programLabel: 'BSIT 2A',
  schoolShort: 'CSU',
  yearLevel: YearLevel.second,
);

/// Onboarding answers before the student changes anything: only the school
/// shown on frame 96 is filled in. // sample
const sampleOnboardingPrefs = OnboardingPrefs(schoolId: 'csu');

/// Default of the ranking privacy sheet (133).
const sampleRankingVisibility = RankingVisibility.nickname;

/// PP1's numbers and badges. The design's "DS Week 6 Reviewer" is the
/// student's own Number Systems reviewer here, and the helpful marks cover
/// more than the one quiz CF16 counts (42), so 58 (INC-99).
const sampleProfileSummary = ProfileSummary(
  reviewersShared: 14,
  reviewersPrivate: 3,
  bestStreakDays: 21,
  helpedClassmates: 86,
  topReviewer: 'Number Systems Reviewer',
  topReviewerStudents: 41,
  topReviewerHelped: 12,
  helpfulMarks: 58,
  badges: [
    ProfileBadge(
      id: 'badge-comeback',
      title: 'Comeback',
      caption: '+20 on a retake',
      kind: BadgeKind.comeback,
    ),
    ProfileBadge(
      id: 'badge-helper',
      title: 'Helper',
      caption: '10 classmates',
      kind: BadgeKind.helper,
    ),
    ProfileBadge(
      id: 'badge-exam-ready',
      title: 'Exam ready',
      caption: '80% readiness',
      kind: BadgeKind.examReady,
    ),
    ProfileBadge(
      id: 'badge-mistake-fixer',
      title: 'Mistake fixer',
      caption: '50 fixed',
      kind: BadgeKind.mistakeFixer,
      earned: false,
    ),
  ],
);
