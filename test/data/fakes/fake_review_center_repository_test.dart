import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_review_center_repository.dart';
import 'package:classmeet/data/fakes/samples/review_center_samples.dart';
import 'package:classmeet/data/models/review_center.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

/// A Thursday afternoon.
final _now = DateTime(2026, 12, 10, 15, 30);

void main() {
  late FakeReviewCenterRepository repo;

  setUp(
    () => repo = FakeReviewCenterRepository(
      FakeConfig.instant,
      clock: () => _now,
    ),
  );

  test('CF7: CPA Review Butuan with its numbers', () async {
    final center = await repo.fetchReviewCenter(cpaReviewButuan);
    expect(center.name, 'CPA Review Butuan');
    expect(center.kind, 'Organization');
    expect(center.batch, 'Batch 2027');
    expect(center.exam, 'May board exam');
    expect(center.verified, isTrue);
    expect(
      center.boardExamOn,
      DateTime(2026, 12, 10).add(const Duration(days: 214)),
    );
    expect((center.mockExamsTaken, center.mockExamsTotal), (2, 6));
    expect(center.readiness, 0.58);
  });

  test('the three programs, in the design order', () async {
    final programs = (await repo.fetchReviewCenter(cpaReviewButuan)).programs;
    expect(programs.map((p) => p.code), ['FAR', 'AFAR', null]);
    expect(programs.map((p) => p.title), [
      'Financial Accounting',
      'Advanced Accounting',
      'Taxation',
    ]);
    expect(programs.map((p) => p.reviewer), [
      'Prof. Dela Peña',
      'Prof. Villanueva',
      'Prof. Uy',
    ]);
    expect(programs.map((p) => p.moduleCount), [12, 10, 8]);
    expect(programs.map((p) => p.progress), [0.4, 0.15, 0]);
    expect(programs.map((p) => p.format), [
      ReviewProgramFormat.lectures,
      ReviewProgramFormat.lectures,
      ReviewProgramFormat.modules,
    ]);
  });

  group('the next mock exam', () {
    test('the first Saturday at least 3 days away, 8:00 AM', () async {
      final exam = (await repo.fetchReviewCenter(
        cpaReviewButuan,
      )).nextMockExam!;
      expect(exam.title, 'Mock board exam 2');
      // Thursday Dec 10 + 3 = Sunday Dec 13, so the Saturday after.
      expect(exam.startsAt, DateTime(2026, 12, 19, 8));
      expect(exam.venue, 'On-site or in the app');
      expect(exam.itemCount, 100);
      expect(exam.reminderSet, isFalse);
    });

    test('on a Wednesday it is that week\'s Saturday', () async {
      final center = cpaReviewButuanAt(DateTime(2026, 12, 9, 23, 59));
      expect(center.nextMockExam!.startsAt, DateTime(2026, 12, 12, 8));
    });

    test('a reminder sticks, and turns off again', () async {
      final on = await repo.setMockExamReminder(
        cpaReviewButuan,
        'mock-2',
        on: true,
      );
      expect(on.reminderSet, isTrue);
      final center = await repo.fetchReviewCenter(cpaReviewButuan);
      expect(center.nextMockExam!.reminderSet, isTrue);
      expect(
        (await repo.fetchReviewCenters()).single.nextMockExam!.reminderSet,
        isTrue,
      );

      await repo.setMockExamReminder(cpaReviewButuan, 'mock-2', on: false);
      final again = await repo.fetchReviewCenter(cpaReviewButuan);
      expect(again.nextMockExam!.reminderSet, isFalse);
    });

    test('an unknown exam throws', () {
      expect(
        repo.setMockExamReminder(cpaReviewButuan, 'mock-9', on: true),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  test('the list holds the one center', () async {
    final centers = await repo.fetchReviewCenters();
    expect(centers.map((c) => c.id), [cpaReviewButuan]);
  });

  test('an unknown center throws', () {
    expect(repo.fetchReviewCenter('nope'), throwsA(isA<RepositoryException>()));
  });

  test('empty: no centers listed, the center still opens by id', () async {
    final empty = FakeReviewCenterRepository(_empty, clock: () => _now);
    expect(await empty.fetchReviewCenters(), isEmpty);
    expect(
      (await empty.fetchReviewCenter(cpaReviewButuan)).name,
      'CPA Review Butuan',
    );
  });

  test('error: every call fails', () {
    final failing = FakeReviewCenterRepository(_error, clock: () => _now);
    expect(failing.fetchReviewCenters(), throwsA(isA<RepositoryException>()));
    expect(
      failing.fetchReviewCenter(cpaReviewButuan),
      throwsA(isA<RepositoryException>()),
    );
    expect(
      failing.setMockExamReminder(cpaReviewButuan, 'mock-2', on: true),
      throwsA(isA<RepositoryException>()),
    );
  });
}
