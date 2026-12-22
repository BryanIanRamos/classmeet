import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_profile_repository.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:classmeet/data/models/support.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  late FakeProfileRepository repo;
  setUp(() => repo = FakeProfileRepository(FakeConfig.instant));

  test('the sample owl picture is a registered image', () {
    expect(AppImages.all.map((i) => i.path), contains(sampleOwlAvatar));
  });

  test('fetchProfile returns the design student', () async {
    final p = await repo.fetchProfile();
    expect(p.username, 'Bryan');
    expect(p.nickname, 'Owl_4821');
    expect(p.programLabel, 'BSIT 2A');
    expect(p.schoolShort, 'CSU');
    expect(p.yearLevel, YearLevel.second);
    expect(p.email, 'student@example.com');
  });

  test('onboarding prefs persist', () async {
    expect((await repo.fetchOnboardingPrefs()).schoolId, 'csu');
    await repo.saveOnboardingPrefs(
      const OnboardingPrefs(yearLevel: YearLevel.third, programId: 'csu-bsit'),
    );
    final prefs = await repo.fetchOnboardingPrefs();
    expect(prefs.yearLevel, YearLevel.third);
    expect(prefs.programId, 'csu-bsit');
  });

  test('ranking visibility persists', () async {
    expect(await repo.fetchRankingVisibility(), sampleRankingVisibility);
    await repo.saveRankingVisibility(RankingVisibility.anonymous);
    expect(await repo.fetchRankingVisibility(), RankingVisibility.anonymous);
  });

  test('empty scenario still serves the profile', () async {
    final r = FakeProfileRepository(_empty);
    expect((await r.fetchProfile()).nickname, 'Owl_4821');
  });

  test('error scenario throws', () {
    final r = FakeProfileRepository(_error);
    expect(r.fetchProfile(), throwsA(isA<RepositoryException>()));
    expect(r.fetchOnboardingPrefs(), throwsA(isA<RepositoryException>()));
    expect(
      r.saveOnboardingPrefs(const OnboardingPrefs()),
      throwsA(isA<RepositoryException>()),
    );
    expect(r.fetchRankingVisibility(), throwsA(isA<RepositoryException>()));
    expect(
      r.saveRankingVisibility(RankingVisibility.nickname),
      throwsA(isA<RepositoryException>()),
    );
  });

  group('saveProfile', () {
    test('stores the edits, trimmed, and later reads return them', () async {
      final saved = await repo.saveProfile(
        sampleUser.copyWith(
          username: '  Bry ',
          programLabel: ' BSCS 3B ',
          schoolShort: 'FSUU',
          yearLevel: YearLevel.third,
          avatarAsset: () => null,
          email: 'other@example.com',
          nickname: 'Owl_1',
        ),
      );
      expect(saved.username, 'Bry');
      expect(saved.programLabel, 'BSCS 3B');
      expect(saved.schoolShort, 'FSUU');
      expect(saved.yearLevel, YearLevel.third);
      expect(saved.avatarAsset, isNull);
      // Not editable here.
      expect(saved.email, sampleUser.email);
      expect(saved.nickname, sampleUser.nickname);
      expect((await repo.fetchProfile()).username, 'Bry');
    });

    test('refuses a short or long username and an empty program', () async {
      for (final bad in [
        sampleUser.copyWith(username: ' ab '),
        sampleUser.copyWith(username: 'a' * 21),
        sampleUser.copyWith(programLabel: '  '),
        sampleUser.copyWith(programLabel: 'B' * 21),
      ]) {
        await expectLater(
          repo.saveProfile(bad),
          throwsA(isA<RepositoryException>()),
        );
      }
      expect((await repo.fetchProfile()).username, sampleUser.username);
    });

    test('fails in the error scenario', () {
      expect(
        FakeProfileRepository(_error).saveProfile(sampleUser),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  group('FakeProfileRepository: data and feedback', () {
    test('counts copy requests and marks a deletion', () async {
      final repo = FakeProfileRepository(FakeConfig.instant);
      await repo.requestDataCopy();
      await repo.requestDataCopy();
      await repo.deleteAccount();
      expect(repo.dataCopies, 2);
      expect(repo.deleted, isTrue);
    });

    test('keeps a trimmed message and refuses a short one', () async {
      final repo = FakeProfileRepository(FakeConfig.instant);
      await repo.sendFeedback(
        topic: FeedbackTopic.bug,
        message: '  The timer froze.  ',
      );
      expect(repo.feedback.single, (
        topic: FeedbackTopic.bug,
        message: 'The timer froze.',
      ));
      await expectLater(
        repo.sendFeedback(topic: FeedbackTopic.idea, message: ' too short '),
        throwsA(isA<RepositoryException>()),
      );
      expect(repo.feedback, hasLength(1));
    });

    test('fails in the error scenario', () {
      expect(
        FakeProfileRepository(_error).sendFeedback(
          topic: FeedbackTopic.other,
          message: 'Long enough message',
        ),
        throwsA(isA<RepositoryException>()),
      );
    });
  });
}
