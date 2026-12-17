import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/play_hub_providers.dart';
import 'package:classmeet/features/play/application/play_providers.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_hub_test_helpers.dart';

void main() {
  group('invalidatePlayHub', () {
    test('reloads the balances, the week, the banner and the list', () async {
      final wallet = StubWallet();
      final quizzes = StubQuizzes(continueQuiz: quiz('c'));
      final quests = StubQuests();
      final container = ProviderContainer(
        overrides: stubOverrides(
          quizzes: quizzes,
          wallet: wallet,
          quests: quests,
        ),
      );
      addTearDown(container.dispose);

      Future<void> readAll() async {
        await container.read(walletProvider.future);
        await container.read(loginRewardsProvider.future);
        await container.read(continueQuizProvider.future);
        await container.read(myQuizzesProvider.future);
      }

      List<int> loads() => [
        wallet.calls,
        quests.calls,
        quizzes.continueCalls,
        quizzes.listCalls,
      ];

      await readAll();
      expect(loads(), [1, 1, 1, 1]);
      await readAll();
      expect(loads(), [1, 1, 1, 1], reason: 'cached until invalidated');

      invalidatePlayHub(container.invalidate);
      await readAll();
      expect(loads(), [2, 2, 2, 2]);
    });

    test('leaves the other repositories alone', () async {
      final container = ProviderContainer(
        overrides: stubOverrides(quizzes: StubQuizzes()),
      );
      addTearDown(container.dispose);
      final before = container.read(walletRepositoryProvider);

      invalidatePlayHub(container.invalidate);
      expect(container.read(walletRepositoryProvider), same(before));
    });
  });
}
