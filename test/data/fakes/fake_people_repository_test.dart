import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_people_repository.dart';
import 'package:classmeet/data/fakes/samples/material_samples.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/fakes/samples/reader_samples.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  late FakePeopleRepository repo;

  setUp(() => repo = FakePeopleRepository(FakeConfig.instant));

  test('a profile: counts from the follow graph, works, follows you', () async {
    final ara = await repo.fetchPerson(araMatiasId);
    expect(ara.person.name, 'Ara Matias');
    expect(ara.person.handle, '@ara.m');
    expect(ara.person.isMe, isFalse);
    expect(ara.programLabel, 'BSCS 3A');
    expect(ara.schoolShort, 'CSU');
    expect(ara.followers, 7);
    expect(ara.following, 3);
    expect(ara.followsMe, isFalse);
    expect(ara.bestStreakDays, 34);
    expect(ara.works.map((w) => (w.kind, w.itemId, w.code)), [
      (SharedKind.reviewer, 'data-structures-algorithms', 'R7DA'),
    ]);

    final friend = await repo.fetchPerson('ara-dela-cruz');
    expect(friend.followsMe, isTrue);
    expect(friend.works, isEmpty);

    final rhea = await repo.fetchPerson(rheaSantosId);
    expect(rhea.works, hasLength(2));
    expect(rhea.following, 0);
  });

  test("the student's own profile", () async {
    final me = await repo.fetchPerson(sampleUser.id);
    expect(me.person.isMe, isTrue);
    expect(me.person.name, 'Bryan');
    expect(me.person.handle, '@bryan');
    expect(me.person.caption, 'BSIT 2A · CSU');
    expect(me.followers, 5);
    expect(me.following, 3);
  });

  test('lists: the student first, then by name', () async {
    final followers = await repo.fetchFollowers(araMatiasId);
    expect(followers.first.isMe, isTrue);
    expect(followers.skip(1).map((p) => p.name), [
      'Ara Dela Cruz',
      'Carla Mendoza',
      'Joshua Bete',
      'Kim Navarro',
      'Miguel Tan',
      'Paolo Reyes',
    ]);
    final following = await repo.fetchFollowing(araMatiasId);
    expect(following.map((p) => p.name), [
      'Joshua Bete',
      'Leo Santos',
      'Prof. Rhea Santos',
    ]);
  });

  test('follow and unfollow change the counts and lists', () async {
    expect(await repo.fetchFollowingIds(), {
      'ara-dela-cruz',
      araMatiasId,
      rheaSantosId,
    });
    expect(
      await repo.setFollowing(joshuaBeteId, follow: true),
      contains(joshuaBeteId),
    );
    expect((await repo.fetchPerson(joshuaBeteId)).followers, 4);
    expect((await repo.fetchFollowers(joshuaBeteId)).first.id, sampleUser.id);
    expect((await repo.fetchPerson(sampleUser.id)).following, 4);

    // Following twice changes nothing.
    await repo.setFollowing(joshuaBeteId, follow: true);
    expect((await repo.fetchPerson(joshuaBeteId)).followers, 4);

    final after = await repo.setFollowing(araMatiasId, follow: false);
    expect(after, isNot(contains(araMatiasId)));
    expect((await repo.fetchPerson(araMatiasId)).followers, 6);
  });

  test('unknown ids and following yourself throw', () {
    expect(() => repo.fetchPerson('nope'), throwsA(isA<RepositoryException>()));
    expect(
      () => repo.fetchFollowers('nope'),
      throwsA(isA<RepositoryException>()),
    );
    expect(
      () => repo.setFollowing('nope', follow: true),
      throwsA(isA<RepositoryException>()),
    );
    expect(
      () => repo.setFollowing(sampleUser.id, follow: true),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('empty: the same people, no follows and no works', () async {
    final empty = FakePeopleRepository(_empty);
    final ara = await empty.fetchPerson(araMatiasId);
    expect((ara.followers, ara.following), (0, 0));
    expect(ara.works, isEmpty);
    expect(await empty.fetchFollowers(araMatiasId), isEmpty);
    expect(await empty.fetchFollowingIds(), isEmpty);
  });

  test('the error scenario throws', () {
    final failing = FakePeopleRepository(_error);
    expect(
      failing.fetchPerson(araMatiasId),
      throwsA(isA<RepositoryException>()),
    );
    expect(failing.fetchFollowingIds(), throwsA(isA<RepositoryException>()));
  });

  test('samples hang together', () {
    final ids = {for (final p in samplePersons) p.id};
    expect(ids, hasLength(samplePersons.length));
    for (final entry in sampleFollows.entries) {
      expect(ids, contains(entry.key));
      expect(ids, containsAll(entry.value));
      expect(entry.value, isNot(contains(entry.key)));
    }
    final codes = {for (final w in sampleSharedWorks) w.code};
    expect(codes, hasLength(sampleSharedWorks.length));
    for (final work in sampleSharedWorks) {
      expect(ids, contains(work.ownerId));
      // Each work opens in the reader on this phone.
      expect(sampleSections, contains(work.itemId));
    }
    final now = DateTime(2026, 12, 13);
    for (final m in [...sampleMaterials(now), ...classReviewerMaterials(now)]) {
      if (m.ownerId case final owner?) expect(ids, contains(owner));
    }
  });
}
