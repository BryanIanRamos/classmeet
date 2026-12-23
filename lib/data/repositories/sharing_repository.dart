import '../models/sharing.dart';

/// Sharing (v2 CF10, CF14–CF16): what was shared with the student, how
/// the student shares a quiz, shared links and the stats of the student's
/// own quizzes. Calls on an unknown id throw a `RepositoryException`.
abstract interface class SharingRepository {
  /// What friends and classes shared with the student (CF10), newest
  /// first.
  Future<List<SharedItem>> fetchSharedWithMe();

  /// How the student's quiz [quizId] is shared (CF14).
  Future<ShareSettings> fetchShareSettings(String quizId);

  /// Saves [settings] and returns them. Challenge mode needs a best score.
  Future<ShareSettings> saveShareSettings(ShareSettings settings);

  /// What the link with [code] shows (CF15); throws for an unknown code or
  /// a private quiz.
  Future<SharedLinkPreview> fetchLinkPreview(String code);

  /// How the student's quiz [quizId] is doing (CF16).
  Future<CreatorStats> fetchCreatorStats(String quizId);

  /// "Show ranking on this quiz" (CF14 and CF16 share it); returns the
  /// stats after the change.
  Future<CreatorStats> setShowRanking(String quizId, {required bool show});
}
