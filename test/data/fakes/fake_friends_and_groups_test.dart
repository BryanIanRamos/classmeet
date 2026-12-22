import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_friends_repository.dart';
import 'package:classmeet/data/fakes/fake_group_repository.dart';
import 'package:classmeet/data/fakes/samples/friends_samples.dart';
import 'package:classmeet/data/fakes/samples/group_samples.dart';
import 'package:classmeet/data/models/groups.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

/// A Thursday morning, like the planner's designs.
final _now = DateTime(2026, 11, 26, 9, 41);

void main() {
  group('FakeFriendsRepository', () {
    late FakeFriendsRepository repo;

    setUp(() => repo = FakeFriendsRepository(FakeConfig.instant));

    test('friends: studying now first, with their lines', () async {
      final friends = await repo.fetchFriends();
      expect(friends.map((f) => f.name), [
        'Ara Dela Cruz',
        'Joshua Reyes',
        'Eya Santos',
        'Jomar Villanueva',
        'Bea Lim',
      ]);
      expect(friends.where((f) => f.status.isActive), hasLength(3));
      expect(friends.first.activity, 'Reviewing ITE 13');
      expect(friends.first.streakDays, 12);
      expect(friends[1].status.canChallenge, isTrue);
      expect(friends[2].status.canChallenge, isFalse);
    });

    test('requests: accept makes a friend, decline drops it', () async {
      expect((await repo.fetchRequests()).map((r) => r.name), [
        'Mika Ramos',
        'Leo Santos',
      ]);
      final mika = await repo.answerRequest('mika-ramos', accept: true);
      expect(mika!.name, 'Mika Ramos');
      expect(await repo.answerRequest('leo-santos', accept: false), isNull);
      expect(await repo.fetchRequests(), isEmpty);
      final friends = await repo.fetchFriends();
      expect(friends.map((f) => f.id), contains('mika-ramos'));
      expect(friends.map((f) => f.id), isNot(contains('leo-santos')));
      expect(await repo.searchPeople('mika'), isEmpty, reason: 'a friend now');
      expect(
        () => repo.answerRequest('mika-ramos', accept: true),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('cheer sticks', () async {
      expect((await repo.cheer('eya-santos')).cheered, isTrue);
      final eya = (await repo.fetchFriends()).firstWhere(
        (f) => f.id == 'eya-santos',
      );
      expect(eya.cheered, isTrue);
      expect(() => repo.cheer('nobody'), throwsA(isA<RepositoryException>()));
    });

    test('suggestions, search, requests and codes', () async {
      final suggestions = await repo.fetchSuggestions();
      expect(suggestions.classTitle, 'ITE 13');
      expect(suggestions.people.map((p) => p.name), [
        'Kim Navarro',
        'Miguel Tan',
      ]);
      expect(suggestions.people.first.caption, 'BSIT 2A · 3 mutual friends');

      expect(await repo.searchPeople('  '), isEmpty);
      expect((await repo.searchPeople('@kim')).single.id, 'kim-navarro');
      expect((await repo.searchPeople('REYES')).single.id, 'paolo-reyes');
      expect(await repo.searchPeople('ara'), isEmpty, reason: 'a friend');

      expect((await repo.sendRequest('kim-navarro')).requested, isTrue);
      expect((await repo.fetchSuggestions()).people.first.requested, isTrue);
      expect(
        () => repo.sendRequest('nobody'),
        throwsA(isA<RepositoryException>()),
      );

      expect((await repo.findByCode('carla.m')).name, 'Carla Mendoza');
      expect((await repo.findByCode(' @Leo.S ')).id, 'leo-santos');
      expect(
        () => repo.findByCode('@nobody'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('code and open requests', () async {
      expect(await repo.fetchFriendCode(), sampleFriendCode);
      expect(await repo.fetchOpenRequests(), isFalse);
      expect(await repo.setOpenRequests(open: true), isTrue);
      expect(await repo.fetchOpenRequests(), isTrue);
    });

    test('empty: nobody, but the code', () async {
      final empty = FakeFriendsRepository(_empty);
      expect(await empty.fetchFriends(), isEmpty);
      expect(await empty.fetchRequests(), isEmpty);
      expect((await empty.fetchSuggestions()).people, isEmpty);
      expect(await empty.searchPeople('kim'), isEmpty);
      expect(await empty.fetchFriendCode(), sampleFriendCode);
    });

    test('the error scenario throws', () {
      final failing = FakeFriendsRepository(_error);
      expect(failing.fetchFriends(), throwsA(isA<RepositoryException>()));
      expect(failing.fetchSuggestions(), throwsA(isA<RepositoryException>()));
    });
  });

  group('FakeGroupRepository', () {
    late FakeGroupRepository repo;

    setUp(
      () => repo = FakeGroupRepository(FakeConfig.instant, clock: () => _now),
    );

    test('groups', () async {
      final groups = await repo.fetchGroups();
      expect(groups.map((g) => g.name), [
        'ITE 13 Review Squad',
        'CSC 120 Lab Buddies',
        'Purposive Comm',
      ]);
      expect(groups.first.memberCount, 5);
      expect(groups.first.newThreads, 2);
      expect(groups[1].note, 'battle tonight');
    });

    test('the squad room: split, threads, files, battle', () async {
      final room = await repo.fetchRoom(ite13SquadId);
      expect(room.split!.title, 'Topic split for Midterms');
      expect(room.split!.rows.map((r) => (r.topic, r.assignee)), [
        ('Week 1 to 2', 'Ara'),
        ('Week 3', 'Eya'),
        ('Week 4', 'Joshua'),
        ('Week 5', 'You'),
      ]);
      expect(room.threads.map((t) => (t.title, t.author, t.replies)), [
        ('Who has the Week 3 slides?', 'Eya', 3),
        ('Battle Friday 8 PM?', 'Joshua', 6),
        ('Hard question: binary of 13', 'Ara', 4),
      ]);
      expect(room.threads.map((t) => _now.difference(t.lastActivity)), [
        const Duration(hours: 1),
        const Duration(hours: 3),
        const Duration(days: 1),
      ]);
      expect(room.files.map((f) => f.materialId), ['week-3', 'week-2']);
      final battle = room.battles.single;
      expect(battle.lobbyId, sampleBattleLobbyId);
      expect(battle.startsAt, DateTime(2026, 11, 27, 20), reason: 'Friday');
      final csc = await repo.fetchRoom('csc120-lab-buddies');
      expect(csc.split, isNull);
      expect(csc.battles.single.startsAt, DateTime(2026, 11, 26, 20));
      expect(() => repo.fetchRoom('nope'), throwsA(isA<RepositoryException>()));
    });

    test('messages, a reply and a new thread', () async {
      final messages = await repo.fetchMessages(
        ite13SquadId,
        'thread-week3-slides',
      );
      expect(messages, hasLength(4));
      expect(messages.first.text, 'Who has the Week 3 slides?');
      expect(messages.last.isYou, isTrue);

      final sent = await repo.postMessage(
        ite13SquadId,
        'thread-binary-13',
        '  Thanks, that helps!  ',
      );
      expect(sent.text, 'Thanks, that helps!');
      expect(sent.sentAt, _now);
      final room = await repo.fetchRoom(ite13SquadId);
      expect(room.threads.first.id, 'thread-binary-13');
      expect(room.threads.first.replies, 5);
      expect(
        () => repo.postMessage(ite13SquadId, 'thread-binary-13', ' '),
        throwsA(isA<RepositoryException>()),
      );

      final thread = await repo.createThread(ite13SquadId, 'Quiz 4 tips?');
      expect(thread.author, TopicAssignment.you);
      expect(thread.replies, 0);
      expect((await repo.fetchRoom(ite13SquadId)).threads.first.id, thread.id);
      expect(
        (await repo.fetchMessages(ite13SquadId, thread.id)).single.text,
        'Quiz 4 tips?',
      );
      expect(
        () => repo.fetchMessages(ite13SquadId, 'nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('create and join', () async {
      final made = await repo.createGroup('  Night owls ');
      expect(made.name, 'Night owls');
      expect(made.memberCount, 1);
      expect((await repo.fetchGroups()).first.id, made.id);
      expect((await repo.fetchRoom(made.id)).threads, isEmpty);
      expect(() => repo.createGroup(' '), throwsA(isA<RepositoryException>()));

      final joined = await repo.joinGroup('circle-2026');
      expect(joined.name, 'DS Study Circle');
      expect(joined.memberCount, 7);
      expect((await repo.joinGroup('CIRCLE-2026')).id, joined.id);
      expect((await repo.fetchGroups()), hasLength(5));
      expect((await repo.joinGroup('squad-4821')).id, ite13SquadId);
      expect(() => repo.joinGroup('NOPE'), throwsA(isA<RepositoryException>()));
    });

    test('lobbies and a challenge', () async {
      final lobby = await repo.fetchBattleLobby(sampleBattleLobbyId);
      expect(lobby.subject, 'ITE 13');
      expect(lobby.scope, 'Week 1 to 4');
      expect(lobby.questions, 15);
      expect(lobby.secondsEach, 20);
      expect(lobby.typesLabel, 'Mixed types');
      expect(lobby.players.map((p) => p.name), ['You', 'Ara', 'Eya', 'Joshua']);
      expect(lobby.readyCount, 3);

      final challenge = await repo.challenge(
        friendId: 'joshua-reyes',
        friendName: 'Joshua Reyes',
      );
      expect(challenge.players.map((p) => (p.name, p.state)), [
        ('You', BattlePlayerState.ready),
        ('Joshua', BattlePlayerState.invited),
      ]);
      expect(challenge.players.last.personId, 'joshua-reyes');
      expect(challenge.quizId, sampleBattleLobby.quizId);
      expect((await repo.fetchBattleLobby(challenge.id)).id, challenge.id);
      expect(
        () => repo.fetchBattleLobby('nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('empty: no groups, lobbies still open', () async {
      final empty = FakeGroupRepository(_empty, clock: () => _now);
      expect(await empty.fetchGroups(), isEmpty);
      expect(
        (await empty.fetchBattleLobby(sampleBattleLobbyId)).id,
        sampleBattleLobbyId,
      );
    });
  });
}
