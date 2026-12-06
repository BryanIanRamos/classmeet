import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  late FakeWalletRepository repo;
  setUp(() => repo = FakeWalletRepository(FakeConfig.instant));

  test('sample wallet, reward progress and streak match the design', () async {
    final w = await repo.fetchWallet();
    expect(w.talons, 24);
    expect(w.studyPoints, 300);
    final p = await repo.fetchRewardProgress();
    expect((p.nextRewardTalons, p.done, p.total), (16, 171, 300));
    final s = await repo.fetchStreak();
    expect((s.days, s.freezesLeft), (6, 1));
  });

  test('spendTalons persists', () async {
    final after = await repo.spendTalons(1, reason: 'explain');
    expect(after.talons, 23);
    expect((await repo.fetchWallet()).talons, 23);
  });

  test('spendTalons beyond the balance fails and keeps the balance', () async {
    await expectLater(
      repo.spendTalons(25, reason: 'x'),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      repo.spendTalons(0, reason: 'x'),
      throwsA(isA<RepositoryException>()),
    );
    expect((await repo.fetchWallet()).talons, 24);
  });

  test('earn adds to every balance and persists', () async {
    final before = await repo.fetchWallet();
    await repo.earn(talons: 5, studyPoints: 10, xp: 2);
    final after = await repo.fetchWallet();
    expect(after.talons, 29);
    expect(after.studyPoints, 310);
    expect(after.xp, before.xp + 2);
    expect(repo.earn(talons: -1), throwsA(isA<RepositoryException>()));
  });

  test('the sample streak studied the 6 days up to today (SS1)', () async {
    final repo = FakeWalletRepository(
      FakeConfig.instant,
      clock: () => DateTime(2026, 11, 28, 9), // a Saturday
    );
    final s = await repo.fetchStreak();
    expect(s.studiedDays, [
      for (var d = 23; d <= 28; d++) DateTime(2026, 11, d),
    ]);
    expect(s.studiedOn(DateTime(2026, 11, 22)), isFalse);
  });

  group('talon history (AH4)', () {
    final now = DateTime(2026, 12, 6, 15, 30);
    late FakeWalletRepository dated;
    setUp(
      () => dated = FakeWalletRepository(FakeConfig.instant, clock: () => now),
    );

    (int, String, DateTime) row(TalonEntry e) => (e.amount, e.source, e.at);

    test('the sample entries, newest first, dated from today', () async {
      final today = DateTime(2026, 12, 6);
      expect((await dated.fetchTalonHistory()).map(row), [
        (5, 'Daily General Knowledge Quiz', today),
        (-2, 'AI quiz · Week 2: Number Systems', today),
        (5, 'Study streak reward', DateTime(2026, 12, 5, 12)),
        (2, 'Weekly survey', DateTime(2026, 12, 3)),
      ]);
    });

    test('earning and spending talons are recorded on top', () async {
      await dated.earn(talons: 3, reason: 'Weekly Survey');
      await dated.earn(studyPoints: 10, xp: 2);
      await dated.earn(talons: 1);
      await dated.spendTalons(2, reason: 'Generate quiz');
      final history = await dated.fetchTalonHistory();
      expect(history.length, 7);
      expect(history.take(3).map(row), [
        (-2, 'Generate quiz', now),
        (1, FakeWalletRepository.earnedReason, now),
        (3, 'Weekly Survey', now),
      ]);
      expect(history.first.earned, isFalse);
      expect(history[1].earned, isTrue);
    });

    test('a failed spend records nothing', () async {
      await expectLater(
        dated.spendTalons(99, reason: 'x'),
        throwsA(isA<RepositoryException>()),
      );
      expect((await dated.fetchTalonHistory()).length, 4);
    });

    test('the history is a snapshot', () async {
      final history = await dated.fetchTalonHistory();
      expect(() => history.add(history.first), throwsUnsupportedError);
    });
  });

  test('empty scenario still serves the wallet', () async {
    final r = FakeWalletRepository(_empty);
    expect((await r.fetchWallet()).talons, 24);
    expect(await r.fetchTalonHistory(), isEmpty);
  });

  test('error scenario throws', () {
    final r = FakeWalletRepository(_error);
    expect(r.fetchWallet(), throwsA(isA<RepositoryException>()));
    expect(r.fetchRewardProgress(), throwsA(isA<RepositoryException>()));
    expect(r.fetchStreak(), throwsA(isA<RepositoryException>()));
    expect(r.spendTalons(1, reason: 'x'), throwsA(isA<RepositoryException>()));
    expect(r.earn(talons: 1), throwsA(isA<RepositoryException>()));
    expect(r.fetchTalonHistory(), throwsA(isA<RepositoryException>()));
  });
}
