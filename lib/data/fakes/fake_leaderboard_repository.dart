import '../models/leaderboard.dart';
import '../repositories/leaderboard_repository.dart';
import 'fake_config.dart';
import 'samples/leaderboard_samples.dart';

/// [LeaderboardRepository] serving the design's rows, then the rest of the
/// class ([sampleLeaderboardRest]), for every quiz and scope.
class FakeLeaderboardRepository implements LeaderboardRepository {
  const FakeLeaderboardRepository(this._config);

  final FakeConfig _config;

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    String quizId, {
    LeaderboardScope scope = LeaderboardScope.classScope,
    int? limit,
  }) => _config.answerList('fetchLeaderboard', () {
    final all = [...sampleLeaderboard, ...sampleLeaderboardRest];
    if (limit == null || all.length <= limit) return all;
    return [...all.take(limit), ...all.skip(limit).where((e) => e.isYou)];
  });
}
