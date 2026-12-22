import '../models/groups.dart';
import '../repositories/group_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/group_samples.dart';

/// In-memory [GroupRepository] over the CF11–CF13 sample world: three
/// groups, the ITE 13 Review Squad's room (split, three threads, two files,
/// Friday's battle), CSC 120's battle tonight, and one group to join by
/// code. The empty scenario has no groups; lobbies and joining still work.
/// Times come from [clock].
class FakeGroupRepository implements GroupRepository {
  FakeGroupRepository(this._config, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    if (_config.isEmpty) return;
    _groups.addAll(sampleGroups);
    final squad = squadThreads(_clock());
    _threads[ite13SquadId] = [...squad.threads];
    for (final entry in squad.messages.entries) {
      _messages['$ite13SquadId/${entry.key}'] = [...entry.value];
    }
  }

  final FakeConfig _config;
  final DateTime Function() _clock;
  final _groups = <StudyGroup>[];

  /// Threads by group id, newest activity first.
  final _threads = <String, List<GroupThread>>{};

  /// Messages by "group/thread".
  final _messages = <String, List<GroupMessage>>{};
  final _lobbies = <String, BattleLobby>{
    sampleBattleLobbyId: sampleBattleLobby,
    csc120BattleLobbyId: csc120BattleLobby,
  };
  var _created = 0;

  StudyGroup _group(String groupId) => _groups.firstWhere(
    (g) => g.id == groupId,
    orElse: () => throw RepositoryException('Unknown group: $groupId'),
  );

  List<GroupThread> _threadsOf(String groupId) =>
      _threads.putIfAbsent(groupId, () => []);

  @override
  Future<List<StudyGroup>> fetchGroups() =>
      _config.answerList('fetchGroups', () => [..._groups]);

  @override
  Future<StudyGroup> createGroup(String name) =>
      _config.answer('createGroup', () {
        final trimmed = name.trim();
        if (trimmed.isEmpty) {
          throw const RepositoryException('A group needs a name');
        }
        _created++;
        final group = StudyGroup(
          id: 'group-added-$_created',
          name: trimmed,
          code: 'GROUP-${1000 + _created}',
        );
        _groups.insert(0, group);
        return group;
      });

  @override
  Future<StudyGroup> joinGroup(String code) => _config.answer('joinGroup', () {
    final c = code.trim().toUpperCase();
    for (final g in _groups) {
      if (g.code == c) return g;
    }
    if (joinableGroup.code != c) {
      throw RepositoryException('Unknown group code: $code');
    }
    final group = joinableGroup.copyWith(
      memberCount: joinableGroup.memberCount + 1,
    );
    _groups.insert(0, group);
    return group;
  });

  @override
  Future<GroupRoom> fetchRoom(String groupId) =>
      _config.answer('fetchRoom', () {
        final group = _group(groupId);
        final now = _clock();
        return switch (groupId) {
          ite13SquadId => GroupRoom(
            group: group,
            split: squadSplit,
            threads: [..._threadsOf(groupId)],
            files: squadFiles(now),
            battles: [
              GroupBattle(
                lobbyId: sampleBattleLobbyId,
                title: 'ITE 13 · Week 1 to 4',
                startsAt: nextFridayEvening(now),
              ),
            ],
          ),
          'csc120-lab-buddies' => GroupRoom(
            group: group,
            threads: [..._threadsOf(groupId)],
            battles: [
              GroupBattle(
                lobbyId: csc120BattleLobbyId,
                title: 'CSC 120 · Loops and arrays',
                startsAt: DateTime(now.year, now.month, now.day, 20),
              ),
            ],
          ),
          _ => GroupRoom(group: group, threads: [..._threadsOf(groupId)]),
        };
      });

  @override
  Future<List<GroupMessage>> fetchMessages(String groupId, String threadId) =>
      _config.answerList('fetchMessages', () {
        _group(groupId);
        final messages = _messages['$groupId/$threadId'];
        if (messages == null) {
          throw RepositoryException('Unknown thread: $threadId');
        }
        return [...messages];
      });

  @override
  Future<GroupThread> createThread(String groupId, String title) =>
      _config.answer('createThread', () {
        _group(groupId);
        final trimmed = title.trim();
        if (trimmed.isEmpty) {
          throw const RepositoryException('A thread needs a title');
        }
        final threads = _threadsOf(groupId);
        final id = 'thread-added-${threads.length + 1}';
        final now = _clock();
        _messages['$groupId/$id'] = [
          GroupMessage(
            id: 'm1',
            author: TopicAssignment.you,
            text: trimmed,
            sentAt: now,
            isYou: true,
          ),
        ];
        final thread = GroupThread(
          id: id,
          title: trimmed,
          author: TopicAssignment.you,
          lastActivity: now,
        );
        threads.insert(0, thread);
        return thread;
      });

  @override
  Future<GroupMessage> postMessage(
    String groupId,
    String threadId,
    String text,
  ) => _config.answer('postMessage', () {
    _group(groupId);
    final messages = _messages['$groupId/$threadId'];
    if (messages == null) {
      throw RepositoryException('Unknown thread: $threadId');
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw const RepositoryException('A message needs text');
    }
    final message = GroupMessage(
      id: 'm${messages.length + 1}',
      author: TopicAssignment.you,
      text: trimmed,
      sentAt: _clock(),
      isYou: true,
    );
    messages.add(message);
    final threads = _threadsOf(groupId);
    final i = threads.indexWhere((t) => t.id == threadId);
    final thread = threads.removeAt(i);
    threads.insert(
      0,
      thread.copyWith(
        replies: thread.replies + 1,
        lastActivity: message.sentAt,
      ),
    );
    return message;
  });

  @override
  Future<BattleLobby> fetchBattleLobby(String lobbyId) =>
      _config.answer('fetchBattleLobby', () {
        final lobby = _lobbies[lobbyId];
        if (lobby == null) throw RepositoryException('Unknown lobby: $lobbyId');
        return lobby;
      });

  @override
  Future<BattleLobby> challenge({
    required String friendId,
    required String friendName,
  }) => _config.answer('challenge', () {
    final id = 'battle-challenge-${_lobbies.length + 1}';
    final lobby = sampleBattleLobby.copyWith(
      id: id,
      players: [
        sampleBattleLobby.players.first,
        BattlePlayer(name: friendName.split(' ').first, personId: friendId),
      ],
    );
    return _lobbies[id] = lobby;
  });
}
