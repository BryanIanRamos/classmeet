import '../models/leaderboard.dart';
import '../models/onboarding_prefs.dart';
import '../models/profile.dart';
import '../models/support.dart';
import 'repository_exception.dart';

/// The user's profile, onboarding choices (96–99), ranking privacy (133)
/// and the profile's numbers and badges (PP1).
abstract interface class ProfileRepository {
  Future<UserProfile> fetchProfile();

  /// Stores the user's username, picture, school, program and year level
  /// (Edit profile) and returns what was stored: the username and program
  /// trimmed. The id, email and nickname stay as they were. Throws a
  /// [RepositoryException] for a username shorter than 3 or longer than
  /// [UserProfile.maxUsernameLength], or an empty or too long program.
  Future<UserProfile> saveProfile(UserProfile profile);

  Future<OnboardingPrefs> fetchOnboardingPrefs();

  Future<void> saveOnboardingPrefs(OnboardingPrefs prefs);

  Future<RankingVisibility> fetchRankingVisibility();

  Future<void> saveRankingVisibility(RankingVisibility visibility);

  /// Reviewers made, best streak, who the student's work helped, badges.
  Future<ProfileSummary> fetchProfileSummary();

  /// Asks for a copy of everything ClassMeet keeps about the student (RA
  /// 10173), sent to their email.
  Future<void> requestDataCopy();

  /// Deletes the student's account and study data. The caller signs out.
  Future<void> deleteAccount();

  /// Sends a message to the ClassMeet team from Help and feedback. The
  /// message is trimmed and has at least [minFeedbackLength] characters.
  Future<void> sendFeedback({
    required FeedbackTopic topic,
    required String message,
  });
}

/// The shortest feedback message the team takes.
const minFeedbackLength = 10;
