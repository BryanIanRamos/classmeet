import '../models/leaderboard.dart';
import '../models/onboarding_prefs.dart';
import '../models/profile.dart';

/// The user's profile, onboarding choices (96–99), ranking privacy (133)
/// and the profile's numbers and badges (PP1).
abstract interface class ProfileRepository {
  Future<UserProfile> fetchProfile();

  Future<OnboardingPrefs> fetchOnboardingPrefs();

  Future<void> saveOnboardingPrefs(OnboardingPrefs prefs);

  Future<RankingVisibility> fetchRankingVisibility();

  Future<void> saveRankingVisibility(RankingVisibility visibility);

  /// Reviewers made, best streak, who the student's work helped, badges.
  Future<ProfileSummary> fetchProfileSummary();
}
