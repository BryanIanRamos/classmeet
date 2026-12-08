import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_sharing_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/sharing_samples.dart';
import 'package:classmeet/data/models/sharing.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

final _now = DateTime(2026, 11, 26, 9, 41);

void main() {
  late FakeSharingRepository repo;

  setUp(
    () => repo = FakeSharingRepository(FakeConfig.instant, clock: () => _now),
  );

  test('shared with me: five items, two open something', () async {
    final items = await repo.fetchSharedWithMe();
    expect(items.map((i) => i.title), [
      'Intro to Computing Quiz',
      'DS Midterm Practice',
      'Week 3: Hardware',
      'Calculus key terms',
      'Purposive Comm notes',
    ]);
    final challenge = items.first.challenge!;
    expect((challenge.correct, challenge.total), (18, 20));
    expect(challenge.endsAt, _now.add(const Duration(days: 2)));
    expect(items.first.targetId, sampleQuizId);
    expect(items[1].itemCount, 40);
    expect(items[2].fromClass, isTrue);
    expect(items[2].targetId, 'week-3');
    expect(items[3].access.note, 'can copy');
    expect(items[4].access.note, 'view only');
    expect(items.where((i) => i.targetId != null), hasLength(2));
  });

  test('share settings: the sample quiz by link, best 17/20', () async {
    final settings = await repo.fetchShareSettings(sampleQuizId);
    expect(settings.title, 'Intro to Computing Quiz');
    expect(settings.classCode, 'ITE13');
    expect(settings.questionCount, 20);
    expect(settings.author, 'Bryan');
    expect(settings.link, 'classmeet.app/q/7HX2');
    expect(settings.access, ShareAccess.link);
    expect(settings.showRanking, isTrue);
    expect(settings.challengeMode, isTrue);
    expect(settings.bestCorrect, 17);
    final ai = await repo.fetchShareSettings(numberSystemsQuizId);
    expect(ai.access, ShareAccess.private);
    expect(ai.bestCorrect, isNull);
    expect(
      () => repo.fetchShareSettings('nope'),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('saving settings shapes the link preview', () async {
    var preview = await repo.fetchLinkPreview('7hx2');
    expect(preview.sharer, 'Bryan');
    expect(preview.title, 'Intro to Computing Quiz');
    expect(preview.questionCount, 20);
    expect(preview.scoreToBeat, 17);
    expect(preview.topPlayers.map((p) => (p.rank, p.name, p.correct)), [
      (1, 'Ara Dela Cruz', 19),
      (2, 'Bryan', 17),
      (3, 'Owl_2209', 17),
    ]);

    final settings = await repo.fetchShareSettings(sampleQuizId);
    await repo.saveShareSettings(
      settings.copyWith(challengeMode: false, showRanking: false),
    );
    preview = await repo.fetchLinkPreview(sampleShareCode);
    expect(preview.scoreToBeat, isNull);
    expect(preview.topPlayers, isEmpty);

    await repo.saveShareSettings(
      settings.copyWith(access: ShareAccess.private),
    );
    expect(
      () => repo.fetchLinkPreview(sampleShareCode),
      throwsA(isA<RepositoryException>()),
    );
    expect(
      () => repo.fetchLinkPreview('NOPE'),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('a challenge needs a best score', () async {
    final ai = await repo.fetchShareSettings(numberSystemsQuizId);
    expect(
      () => repo.saveShareSettings(ai.copyWith(challengeMode: true)),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('creator stats and the shared ranking switch', () async {
    final stats = await repo.fetchCreatorStats(sampleQuizId);
    expect(stats.plays, 128);
    expect(stats.average, 0.71);
    expect(stats.finished, 0.88);
    expect(stats.helpfulComments, 42);
    expect(stats.hardest.map((q) => (q.number, q.correctShare, q.comments)), [
      (8, 0.38, 24),
      (4, 0.45, 9),
      (9, 0.52, 6),
    ]);
    for (final q in stats.hardest) {
      expect(
        sampleIntroComputingQuestions.map((s) => s.id),
        contains(q.questionId),
      );
    }
    expect(sampleIntroComputingQuestions[7].prompt, contains('output device'));
    expect(stats.showRanking, isTrue);

    final off = await repo.setShowRanking(sampleQuizId, show: false);
    expect(off.showRanking, isFalse);
    expect((await repo.fetchShareSettings(sampleQuizId)).showRanking, isFalse);
    expect((await repo.fetchCreatorStats(numberSystemsQuizId)).plays, 0);
  });

  test('empty: nothing shared, no plays', () async {
    final empty = FakeSharingRepository(_empty, clock: () => _now);
    expect(await empty.fetchSharedWithMe(), isEmpty);
    final stats = await empty.fetchCreatorStats(sampleQuizId);
    expect(stats.plays, 0);
    expect(stats.hardest, isEmpty);
    expect((await empty.fetchLinkPreview(sampleShareCode)).topPlayers, isEmpty);
  });

  test('the error scenario throws', () {
    final failing = FakeSharingRepository(_error, clock: () => _now);
    expect(failing.fetchSharedWithMe(), throwsA(isA<RepositoryException>()));
    expect(
      failing.fetchCreatorStats(sampleQuizId),
      throwsA(isA<RepositoryException>()),
    );
  });
}
