import '../models/people.dart';
import '../repositories/people_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'fake_me.dart';
import 'samples/people_samples.dart';
import 'samples/profile_samples.dart';

/// In-memory [PeopleRepository] over the D-35 sample world: fifteen people,
/// who follows whom ([sampleFollows]) and what others shared by link
/// ([sampleSharedWorks]); the student's own works are what they share
/// beyond Private ([myWorks], D-43). Counts come from the follow graph, so following
/// someone shows at once in their followers. The empty scenario knows the
/// same people with no follows and no shared work.
class FakePeopleRepository implements PeopleRepository {
  FakePeopleRepository(
    this._config, {
    List<SharedWork> Function()? myWorks,
    MeOf? me,
  }) : _myWorks = myWorks ?? (() => const []),
       _meOf = me ?? sampleMe,
       _follows = {
         for (final person in samplePersons)
           person.id: _config.isEmpty
               ? <String>{}
               : {...?sampleFollows[person.id]},
       };

  final FakeConfig _config;

  /// What the student shares beyond Private (D-43), read on each call.
  final List<SharedWork> Function() _myWorks;

  /// The signed-in student, read on each call (D-46).
  final MeOf _meOf;

  /// A person's id → the ids they follow.
  final Map<String, Set<String>> _follows;

  static String get _me => sampleUser.id;

  SamplePerson _personOf(String id) => id == _me
      ? personOfProfile(_meOf())
      : samplePersonOf(id) ??
            (throw RepositoryException('Unknown person: $id'));

  Iterable<String> _followersOf(String id) => [
    for (final entry in _follows.entries)
      if (entry.value.contains(id)) entry.key,
  ];

  /// The student first, then by name.
  List<PersonBrief> _briefs(Iterable<String> ids) {
    final people = [for (final id in ids) briefOf(_personOf(id))];
    return people..sort((a, b) {
      if (a.isMe != b.isMe) return a.isMe ? -1 : 1;
      return a.name.compareTo(b.name);
    });
  }

  @override
  Future<PublicProfile> fetchPerson(String personId) =>
      _config.answer('fetchPerson', () {
        final person = _personOf(personId);
        return PublicProfile(
          person: briefOf(person),
          programLabel: person.program,
          schoolShort: samplePeopleSchool,
          followers: _followersOf(personId).length,
          following: _follows[personId]!.length,
          followsMe: _follows[personId]!.contains(_me),
          bestStreakDays: person.bestStreakDays,
          works: _config.isEmpty
              ? const []
              : personId == _me
              ? _myWorks()
              : [
                  for (final work in sampleSharedWorks)
                    if (work.ownerId == personId) work,
                ],
        );
      });

  @override
  Future<List<PersonBrief>> fetchFollowers(String personId) =>
      _config.answerList('fetchFollowers', () {
        _personOf(personId);
        return _briefs(_followersOf(personId));
      });

  @override
  Future<List<PersonBrief>> fetchFollowing(String personId) =>
      _config.answerList('fetchFollowing', () {
        _personOf(personId);
        return _briefs(_follows[personId]!);
      });

  @override
  Future<Set<String>> fetchFollowingIds() =>
      _config.answer('fetchFollowingIds', () => {..._follows[_me]!});

  @override
  Future<Set<String>> setFollowing(String personId, {required bool follow}) =>
      _config.answer('setFollowing', () {
        _personOf(personId);
        if (personId == _me) {
          throw const RepositoryException("Can't follow yourself");
        }
        final mine = _follows[_me]!;
        follow ? mine.add(personId) : mine.remove(personId);
        return {...mine};
      });
}
