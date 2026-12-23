import 'package:classmeet/data/fakes/fake_classroom_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/class_samples.dart';
import 'package:classmeet/data/fakes/samples/classroom_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/classroom.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

/// A Tuesday afternoon.
final _now = DateTime(2026, 12, 8, 15, 30);

void main() {
  late FakeClassroomRepository repo;

  setUp(
    () => repo = FakeClassroomRepository(FakeConfig.instant, clock: () => _now),
  );

  group('ITE13', () {
    test(
      'the stream: the midterm post with its reviewer, then Quiz 3',
      () async {
        final posts = await repo.fetchPosts(ite13);
        expect(posts.map((p) => p.id), [
          'ite13-post-midterm',
          'ite13-post-quiz3',
        ]);
        final first = posts.first;
        expect(first.author, 'Prof. Santos');
        expect(first.postedAt, _now.subtract(const Duration(hours: 2)));
        expect(first.text, startsWith('Midterm covers Weeks 1–6.'));
        expect(first.materialId, ite13ReviewerId);
        expect(posts.last.reviewQuizId, ite13Quiz3Id);
        expect(posts.last.postedAt.day, 7, reason: 'yesterday');
      },
    );

    test('materials: Week 6 then Week 5, with their details', () async {
      final materials = await repo.fetchMaterials(ite13);
      expect(materials.map((m) => m.week), [6, 6, 5, 5]);
      expect(materials.map((m) => m.kind), [
        ClassMaterialKind.slides,
        ClassMaterialKind.reviewer,
        ClassMaterialKind.slides,
        ClassMaterialKind.practiceSet,
      ]);
      expect((materials[0].pages, materials[0].isNew), (24, true));
      expect(materials[1].readMinutes, 12);
      expect((materials[2].pages, materials[2].isRead), (31, true));
      expect((materials[3].itemCount, materials[3].bestPercent), (10, 80));
      // Every attachment of a post is a class material.
      final ids = materials.map((m) => m.id).toSet();
      for (final post in await repo.fetchPosts(ite13)) {
        if (post.materialId case final id?) expect(ids, contains(id));
      }
    });

    test('quizzes: to do (soonest first), done, missed', () async {
      final quizzes = await repo.fetchQuizzes(ite13);
      expect(quizzes.map((q) => q.status), [
        ClassQuizStatus.toDo,
        ClassQuizStatus.toDo,
        ClassQuizStatus.done,
        ClassQuizStatus.done,
        ClassQuizStatus.missed,
      ]);
      final recap = quizzes[0];
      expect(recap.title, 'Recap quiz: Normalization');
      expect((recap.mode, recap.itemCount), (ClassQuizMode.practice, 5));
      expect(recap.dueAt, DateTime(2026, 12, 8, 23, 59), reason: 'tonight');

      final quiz4 = quizzes[1];
      expect(quiz4.quizId, normalizationQuizId);
      expect(quiz4.timeLimit, const Duration(minutes: 30));
      expect(quiz4.attempts, 1);
      expect(quiz4.dueAt, DateTime(2026, 12, 11, 23, 59), reason: 'Friday');
      expect(quiz4.dueAt!.isAfter(recap.dueAt!), isTrue);

      expect((quizzes[2].score, quizzes[2].itemCount), (18, 20));
      expect(quizzes[2].answersUnlocked, isTrue);
      expect((quizzes[3].attempts, quizzes[3].bestPercent), (null, 80));
      expect(quizzes[4].closedAt!.isBefore(_now), isTrue);
    });

    test('next Friday is never today', () async {
      final friday = DateTime(2026, 12, 11, 9);
      final quizzes = await FakeClassroomRepository(
        FakeConfig.instant,
        clock: () => friday,
      ).fetchQuizzes(ite13);
      expect(quizzes[1].dueAt, DateTime(2026, 12, 18, 23, 59));
    });

    test('one quiz by id; an unknown one throws', () async {
      expect(
        (await repo.fetchQuiz(ite13, ite13Quiz4Id)).title,
        'Quiz 4: Normalization',
      );
      await expectLater(
        repo.fetchQuiz(ite13, 'nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('people: the teacher and five of 38 classmates', () async {
      final roster = await repo.fetchRoster(ite13);
      expect(roster.teacher.name, 'Prof. Rhea Santos');
      expect(roster.teacher.caption, 'Teacher · CSU');
      expect(roster.teacher.isTeacher, isTrue);
      expect(roster.classmateCount, 38);
      expect(roster.classmates.map((m) => m.friendship), [
        Friendship.friends,
        Friendship.none,
        Friendship.none,
        Friendship.requested,
        Friendship.none,
      ]);
    });

    test('Add friend turns a classmate to Requested, and it sticks', () async {
      final kim = await repo.requestFriend(ite13, 'kim-navarro');
      expect(kim.friendship, Friendship.requested);
      final roster = await repo.fetchRoster(ite13);
      expect(roster.classmates[1].friendship, Friendship.requested);
      // A friend stays a friend.
      expect(
        (await repo.requestFriend(ite13, 'ara-dela-cruz')).friendship,
        Friendship.friends,
      );
      await expectLater(
        repo.requestFriend(ite13, 'nobody'),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  group('other classes', () {
    test('a welcome post signed by the teacher, nothing else', () async {
      final posts = await repo.fetchPosts('csc126');
      expect(posts.single.author, 'Prof. Bete');
      expect(
        posts.single.text,
        startsWith('Welcome to Visual Computing Fundamentals!'),
      );
      expect(await repo.fetchMaterials('csc126'), isEmpty);
      expect(await repo.fetchQuizzes('csc126'), isEmpty);
      final roster = await repo.fetchRoster('csc126');
      expect(roster.teacher.name, 'Prof. Joshua Bete');
      expect(roster.classmates, isEmpty);
      expect(roster.classmateCount, 0);
    });

    test('the class a code joins has its page too', () async {
      expect(await repo.fetchPosts(joinableClass.id), hasLength(1));
    });

    test('an unknown class throws', () async {
      await expectLater(
        repo.fetchPosts('nope'),
        throwsA(isA<RepositoryException>()),
      );
      await expectLater(
        repo.fetchRoster('nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('short teacher names', () {
      expect(shortTeacherName('Prof. Rhea Santos'), 'Prof. Santos');
      expect(shortTeacherName('Prof. Santos'), 'Prof. Santos');
    });
  });

  test(
    'the empty scenario: no posts, materials, quizzes or classmates',
    () async {
      final empty = FakeClassroomRepository(_empty, clock: () => _now);
      expect(await empty.fetchPosts(ite13), isEmpty);
      expect(await empty.fetchMaterials(ite13), isEmpty);
      expect(await empty.fetchQuizzes(ite13), isEmpty);
      final roster = await empty.fetchRoster(ite13);
      expect(roster.teacher.name, 'Prof. Rhea Santos');
      expect(roster.classmates, isEmpty);
      expect(roster.classmateCount, 0);
    },
  );

  test('the error scenario throws', () async {
    final failing = FakeClassroomRepository(_error, clock: () => _now);
    await expectLater(
      failing.fetchPosts(ite13),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      failing.fetchRoster(ite13),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('ITE13 shows its section, school, term and size (CF1, CF2)', () {
    final ite = sampleClasses.first;
    expect(ite.section, 'BSIT 2A');
    expect(ite.school, 'Caraga State University');
    expect(ite.term, '1st semester 2026–27');
    expect(ite.studentCount, 38);
    expect(joinableClass.school, 'Caraga State University');
  });
}
