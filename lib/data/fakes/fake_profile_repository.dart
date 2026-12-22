import '../models/leaderboard.dart';
import '../models/onboarding_prefs.dart';
import '../models/profile.dart';
import '../models/support.dart';
import '../repositories/profile_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/profile_samples.dart';

/// In-memory [ProfileRepository]. Saved preferences are returned by later
/// reads.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository(this._config, {DateTime Function()? clock});

  final FakeConfig _config;
  OnboardingPrefs _prefs = sampleOnboardingPrefs;
  RankingVisibility _visibility = sampleRankingVisibility;
  UserProfile _user = sampleUser;

  /// The student as saved so far, for the other fakes (D-46, `MeOf`).
  UserProfile get current => _user;

  /// How the student shows on leaderboards, for the leaderboard fake (D-46).
  RankingVisibility get visibility => _visibility;

  @override
  Future<UserProfile> fetchProfile() =>
      _config.answer('fetchProfile', () => _user);

  @override
  Future<UserProfile> saveProfile(UserProfile profile) =>
      _config.answer('saveProfile', () {
        final username = profile.username.trim();
        final program = profile.programLabel.trim();
        if (username.length < 3 ||
            username.length > UserProfile.maxUsernameLength) {
          throw const RepositoryException('That username does not fit');
        }
        if (program.isEmpty || program.length > UserProfile.maxProgramLength) {
          throw const RepositoryException('That program does not fit');
        }
        return _user = _user.copyWith(
          username: username,
          avatarAsset: () => profile.avatarAsset,
          programLabel: program,
          schoolShort: profile.schoolShort,
          yearLevel: profile.yearLevel,
        );
      });

  @override
  Future<OnboardingPrefs> fetchOnboardingPrefs() =>
      _config.answer('fetchOnboardingPrefs', () => _prefs);

  @override
  Future<void> saveOnboardingPrefs(OnboardingPrefs prefs) =>
      _config.answer('saveOnboardingPrefs', () => _prefs = prefs);

  @override
  Future<RankingVisibility> fetchRankingVisibility() =>
      _config.answer('fetchRankingVisibility', () => _visibility);

  @override
  Future<void> saveRankingVisibility(RankingVisibility visibility) =>
      _config.answer('saveRankingVisibility', () => _visibility = visibility);

  /// How many copies were asked for, for tests.
  int dataCopies = 0;

  /// Whether the account was deleted, for tests.
  bool deleted = false;

  @override
  Future<void> requestDataCopy() =>
      _config.answer('requestDataCopy', () => dataCopies++);

  /// Until the backend (D-18) nothing is stored, so deleting only marks it;
  /// the caller signs out.
  @override
  Future<void> deleteAccount() =>
      _config.answer('deleteAccount', () => deleted = true);

  /// The feedback sent, for tests.
  final List<({FeedbackTopic topic, String message})> feedback = [];

  @override
  Future<void> sendFeedback({
    required FeedbackTopic topic,
    required String message,
  }) => _config.answer('sendFeedback', () {
    final text = message.trim();
    if (text.length < minFeedbackLength) {
      throw const RepositoryException('Feedback is too short');
    }
    feedback.add((topic: topic, message: text));
  });

  @override
  Future<ProfileSummary> fetchProfileSummary() => _config.answer(
    'fetchProfileSummary',
    () => sampleProfileSummary,
    empty: () => const ProfileSummary(),
  );
}
