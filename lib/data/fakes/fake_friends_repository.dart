import '../models/friends.dart';
import '../repositories/friends_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/friends_samples.dart';

/// In-memory [FriendsRepository] over the CF8–CF9 sample world: five
/// friends (three studying now), two requests, six students to find. The
/// empty scenario has no friends, requests or people; the code stays.
class FakeFriendsRepository implements FriendsRepository {
  FakeFriendsRepository(this._config)
    : _friends = _config.isEmpty ? [] : [...sampleFriends],
      _requests = _config.isEmpty ? [] : [...sampleFriendRequests],
      _people = _config.isEmpty ? [] : [...samplePeople];

  final FakeConfig _config;
  final List<Friend> _friends;
  final List<FriendRequest> _requests;
  final List<PersonSuggestion> _people;
  var _openRequests = false;

  bool _isFriend(String id) => _friends.any((f) => f.id == id);

  int _personIndex(String id) {
    final i = _people.indexWhere((p) => p.id == id);
    if (i < 0) throw RepositoryException('Unknown person: $id');
    return i;
  }

  @override
  Future<List<Friend>> fetchFriends() => _config.answerList(
    'fetchFriends',
    () => [
      ..._friends.where((f) => f.status.isActive),
      ..._friends.where((f) => !f.status.isActive),
    ],
  );

  @override
  Future<List<FriendRequest>> fetchRequests() =>
      _config.answerList('fetchRequests', () => [..._requests]);

  @override
  Future<Friend?> answerRequest(String requestId, {required bool accept}) =>
      _config.answer('answerRequest', () {
        final i = _requests.indexWhere((r) => r.id == requestId);
        if (i < 0) throw RepositoryException('Unknown request: $requestId');
        final request = _requests.removeAt(i);
        if (!accept) return null;
        final friend = Friend(
          id: request.id,
          name: request.name,
          activity: 'New friend',
        );
        _friends.add(friend);
        return friend;
      });

  @override
  Future<Friend> cheer(String friendId) => _config.answer('cheer', () {
    final i = _friends.indexWhere((f) => f.id == friendId);
    if (i < 0) throw RepositoryException('Unknown friend: $friendId');
    return _friends[i] = _friends[i].copyWith(cheered: true);
  });

  @override
  Future<FriendSuggestions> fetchSuggestions() => _config.answer(
    'fetchSuggestions',
    () => FriendSuggestions(
      classTitle: suggestionsClassTitle,
      people: [
        for (final id in suggestedPeopleIds)
          if (!_isFriend(id)) ..._people.where((p) => p.id == id),
      ],
    ),
  );

  @override
  Future<List<PersonSuggestion>> searchPeople(String query) =>
      _config.answerList('searchPeople', () {
        final q = query.trim().toLowerCase().replaceFirst('@', '');
        if (q.isEmpty) return const [];
        return [
          for (final p in _people)
            if (!_isFriend(p.id) &&
                (p.username.toLowerCase().contains(q) ||
                    p.name.toLowerCase().contains(q)))
              p,
        ];
      });

  @override
  Future<PersonSuggestion> sendRequest(String personId) =>
      _config.answer('sendRequest', () {
        final i = _personIndex(personId);
        return _people[i] = _people[i].copyWith(requested: true);
      });

  @override
  Future<PersonSuggestion> findByCode(String code) =>
      _config.answer('findByCode', () {
        var c = code.trim().toLowerCase();
        if (!c.startsWith('@')) c = '@$c';
        for (final p in _people) {
          if (p.username == c && !_isFriend(p.id)) return p;
        }
        throw RepositoryException('Unknown friend code: $code');
      });

  @override
  Future<String> fetchFriendCode() =>
      _config.answer('fetchFriendCode', () => sampleFriendCode);

  @override
  Future<bool> fetchOpenRequests() =>
      _config.answer('fetchOpenRequests', () => _openRequests);

  @override
  Future<bool> setOpenRequests({required bool open}) =>
      _config.answer('setOpenRequests', () => _openRequests = open);
}
