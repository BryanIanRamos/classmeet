import '../models/leaderboard.dart';
import '../repositories/leaderboard_repository.dart';
import 'fake_config.dart';
import 'fake_me.dart';
import 'fake_study_log.dart';
import 'samples/leaderboard_samples.dart';
import 'samples/profile_samples.dart';

/// [LeaderboardRepository] serving the design's rows, then the rest of the
/// class ([sampleLeaderboardRest]), for every quiz and scope.
///
/// The student's row is live (D-46): their best finished run of the quiz
/// ([FakeStudyLog.bestOf]) when it beats the sample row, under the name
/// their ranking choice shows (the profile's username or nickname, or
/// anonymous), and the class re-ranked by score, then time.
class FakeLeaderboardRepository implements LeaderboardRepository {
  FakeLeaderboardRepository(
    this._config, {
    FakeStudyLog? log,
    MeOf? me,
    RankingVisibility Function()? visibility,
  }) : _log = log ?? FakeStudyLog(),
       _meOf = me ?? sampleMe,
       _visibilityOf = visibility ?? (() => sampleRankingVisibility);

  final FakeConfig _config;
  final FakeStudyLog _log;
  final MeOf _meOf;
  final RankingVisibility Function() _visibilityOf;

  /// The anonymous name the sample uses for a hidden player.
  static const anonymousName = 'Anonymous Hoot';

  LeaderboardEntry _you(LeaderboardEntry sample, String quizId) {
    final me = _meOf();
    final visibility = _visibilityOf();
    var you = sample.copyWith(
      visibility: visibility,
      name: switch (visibility) {
        RankingVisibility.displayName => me.username,
        RankingVisibility.nickname => me.nickname,
        RankingVisibility.anonymous => anonymousName,
      },
    );
    final best = _log.bestOf(quizId);
    if (best == null) return you;
    final percent = (best.correct * 100 / best.total).round();
    if (percent > you.percent ||
        (percent == you.percent && best.time < you.duration)) {
      you = you.copyWith(
        percent: percent,
        correct: best.correct,
        total: best.total,
        duration: best.time,
      );
    }
    return you;
  }

  @override
  Future<List<LeaderboardEntry>> fetchLeaderboard(
    String quizId, {
    LeaderboardScope scope = LeaderboardScope.classScope,
    int? limit,
  }) => _config.answerList('fetchLeaderboard', () {
    final rows = [
      for (final e in [...sampleLeaderboard, ...sampleLeaderboardRest])
        e.isYou ? _you(e, quizId) : e,
    ];
    // Stable: equal rows keep the sample's order.
    final indexed = rows.indexed.toList()
      ..sort((a, b) {
        final byPercent = b.$2.percent.compareTo(a.$2.percent);
        if (byPercent != 0) return byPercent;
        final byTime = a.$2.duration.compareTo(b.$2.duration);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    final all = [
      for (final (i, (_, e)) in indexed.indexed) e.copyWith(rank: i + 1),
    ];
    if (limit == null || all.length <= limit) return all;
    return [...all.take(limit), ...all.skip(limit).where((e) => e.isYou)];
  });
}
