import '../repositories/game_repository.dart';
import 'fake_config.dart';

/// In-memory [GameRepository]: the best score starts at PP7's 1,180 (0 in
/// the empty scenario) and rises when a run beats it.
class FakeGameRepository implements GameRepository {
  FakeGameRepository(this._config) : _best = _config.isEmpty ? 0 : sampleBest;

  final FakeConfig _config;
  int _best;

  /// "beat your best score (1,180)" (PP7). // sample
  static const sampleBest = 1180;

  @override
  Future<int> fetchStreakRunBest() =>
      _config.answer('fetchStreakRunBest', () => _best);

  @override
  Future<int> saveStreakRunScore(int score) =>
      _config.answer('saveStreakRunScore', () {
        if (score > _best) _best = score;
        return _best;
      });
}
