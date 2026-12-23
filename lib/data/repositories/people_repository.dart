import '../models/people.dart';

/// People and following (D-35): someone's public profile, who follows them
/// and whom they follow, and whom the student follows. Follow is one-way
/// and needs no answer. Calls on an unknown id throw a
/// `RepositoryException`.
abstract interface class PeopleRepository {
  /// [personId]'s profile as other students see it; the student's own id
  /// gives the student's (PP1 reads its counts).
  Future<PublicProfile> fetchPerson(String personId);

  /// Who follows [personId]: the student first, then by name.
  Future<List<PersonBrief>> fetchFollowers(String personId);

  /// Whom [personId] follows: the student first, then by name.
  Future<List<PersonBrief>> fetchFollowing(String personId);

  /// The ids of everyone the student follows.
  Future<Set<String>> fetchFollowingIds();

  /// Follows or unfollows [personId] and returns the ids the student
  /// follows after it. Throws for the student's own id.
  Future<Set<String>> setFollowing(String personId, {required bool follow});
}
