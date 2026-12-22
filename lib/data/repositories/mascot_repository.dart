import '../models/mascot.dart';

/// Owl mascots (D-44): the student's own, which they dress and describe,
/// and everyone else's, as their profiles and games show it.
abstract interface class MascotRepository {
  /// The student's owl, with the traits their activity gives.
  Future<Mascot> fetchMine();

  /// Saves the student's owl and returns it as stored. Throws a
  /// `RepositoryException` when the look wears a piece not earned yet,
  /// more than [Mascot.maxVibes] vibes are picked, or the motto is longer
  /// than [Mascot.maxMottoLength]. The motto is trimmed; traits are the
  /// app's and are ignored.
  Future<Mascot> saveMine(Mascot mascot);

  /// [personId]'s owl; the student's own id gives [fetchMine]'s. Someone
  /// who never dressed theirs has the starter owl. Throws for an unknown
  /// id.
  Future<Mascot> fetchFor(String personId);

  /// What the student has earned, which unlocks owl pieces.
  Future<OwlProgress> fetchProgress();
}
