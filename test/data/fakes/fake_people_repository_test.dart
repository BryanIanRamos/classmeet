import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_people_repository.dart';
import 'package:classmeet/data/fakes/fake_sharing_repository.dart';
import 'package:classmeet/data/fakes/samples/flashcard_samples.dart';
import 'package:classmeet/data/fakes/samples/material_samples.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/reader_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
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
    // A friend shares one of each kind (D-43); another nothing.
    expect(friend.works.map((w) => (w.kind, w.code)), [
      (SharedKind.reviewer, 'R5BH'),
      (SharedKind.quiz, 'Q6NB'),
      (SharedKind.flashcards, 'F3OS'),
    ]);
    expect((await repo.fetchPerson('jomar-villanueva')).works, isEmpty);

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
    // Without the sharing fake the student shares nothing.
    expect(me.works, isEmpty);
  });

  test("the student's own works are their shares beyond Private", () async {
    final sharing = FakeSharingRepository(FakeConfig.instant);
    final people = FakePeopleRepository(
      FakeConfig.instant,
      myWorks: () => sharing.myWorks,
    );
    final me = await people.fetchPerson(sampleUser.id);
    expect(me.works.map((w) => (w.kind, w.code, w.ownerId)), [
      (SharedKind.quiz, sampleShareCode, sampleUser.id),
      (SharedKind.reviewer, sampleReviewerShareCode, sampleUser.id),
    ]);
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
    final now = DateTime(2026, 12, 13);
    final served = {
      for (final m in [
        ...classReviewerMaterials(now),
        ...friendReviewerMaterials(now),
      ])
        m.id: m.ownerId,
    };
    for (final work in sampleSharedWorks) {
      expect(ids, contains(work.ownerId));
      // Each work opens on this phone.
      switch (work.kind) {
        case SharedKind.reviewer:
          expect(sampleSections, contains(work.itemId));
        case SharedKind.quiz:
          expect(sampleNetworkingBasicsQuiz.id, work.itemId);
        case SharedKind.flashcards:
          expect(sharedDecks.map((d) => d.id), contains(work.itemId));
      }
      // A friend's reviewer credits the friend in the reader.
      if (served.containsKey(work.itemId) && work.ownerId != rheaSantosId) {
        expect(served[work.itemId], work.ownerId);
      }
    }
    for (final m in [
      ...sampleMaterials(now),
      ...classReviewerMaterials(now),
      ...friendReviewerMaterials(now),
    ]) {
      if (m.ownerId case final owner?) expect(ids, contains(owner));
    }
  });
}
