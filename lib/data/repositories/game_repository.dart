/// Arcade game records: the Streak Run best score (PP7 "Daily goal: beat
/// your best score (1,180)").
abstract interface class GameRepository {
  /// The best Streak Run score so far; 0 before the first run.
  Future<int> fetchStreakRunBest();

  /// Records a finished run's [score] and returns the best score after it.
  Future<int> saveStreakRunScore(int score);
}
