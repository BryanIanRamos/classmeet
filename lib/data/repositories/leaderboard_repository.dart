import '../models/leaderboard.dart';

/// Rankings for a quiz (132). Only first attempts count.
abstract interface class LeaderboardRepository {
  /// The rows of [scope], best first. With [limit], only the top [limit]
  /// rows, and the student's own row after them when it ranks lower.
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    String quizId, {
    LeaderboardScope scope = LeaderboardScope.classScope,
    int? limit,
  });
}
