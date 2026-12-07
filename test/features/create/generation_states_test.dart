import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_create_repository.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/flashcard.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_editor_screen.dart';
import 'package:classmeet/features/create/presentation/screens/not_enough_talons_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/generation_interrupted_page.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

/// The fake create repository, except that making a deck fails.
class _FailingDecks extends FakeCreateRepository {
  _FailingDecks()
    : super(
        FakeConfig.instant,
        quizzes: FakeQuizRepository(FakeConfig.instant),
        wallet: FakeWalletRepository(FakeConfig.instant),
      );

  @override
  Future<FlashcardDeck> generateFlashcards({
    required String sourceMaterialId,
  }) async => throw const RepositoryException('offline');
}

final _broke = walletProvider.overrideWith((ref) async => const Wallet());

/// The card at (24, 66), the rows 20 under it and 10 apart, all 380 wide.
void _expectStatusGeometry(WidgetTester tester, {required int rows}) {
  final card = tester.getRect(find.byType(AppStatusCard));
  expect(card.topLeft, const Offset(24, 48 + 18));
  expect(card.size, const Size(380, 126));
  var top = card.bottom + 20;
  for (var i = 0; i < rows; i++) {
    final rect = tester.getRect(find.byType(AppInfoRow).at(i));
    expect(rect.top, top, reason: 'row $i');
    expect(rect.size, const Size(380, 69), reason: 'row $i');
    top = rect.bottom + 10;
  }
}

/// The two large buttons pinned at the bottom: 48 tall, 8 apart.
void _expectTwoButtons(WidgetTester tester, String primary, String secondary) {
  final first = tester.getRect(
    find.byWidgetPredicate((w) => w is AppButton && w.label == primary),
  );
  final second = tester.getRect(
    find.byWidgetPredicate((w) => w is AppButton && w.label == secondary),
  );
  expect(first.size, const Size(380, 48));
  expect(second.size, const Size(380, 48));
  expect(second.top - first.bottom, 8);
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('CP11 Not enough Talons', () {
    testWidgets('the quiz: the copy, the balance and the actions', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.quizShort, overrides: [_broke]);
      for (final text in [
        'Not enough Talons',
        'AI CREATION',
        "You're short on credits",
        'This quiz costs 2 Talons. Earn more credits or use the free manual '
            'editor.',
        'Available balance',
        '0 Talons',
        'View ways to earn',
        'Create manually',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.talon);
      expect(card.icon, AppIcons.triangleAlert);
      _expectStatusGeometry(tester, rows: 1);
      _expectTwoButtons(tester, 'View ways to earn', 'Create manually');
    });

    testWidgets('View ways to earn opens Talon credits', (tester) async {
      await pumpHome(tester, location: Routes.quizShort, overrides: [_broke]);
      await _tap(tester, NotEnoughTalonsScreen.earnLabel);
      expect(location(tester), Routes.talonCredits);
      await tester.tap(find.byIcon(AppIcons.chevronLeft).first);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizShort);
    });

    testWidgets('Create manually opens the manual quiz editor', (tester) async {
      await pumpHome(tester, location: Routes.quizShort, overrides: [_broke]);
      await _tap(tester, NotEnoughTalonsScreen.manualLabel);
      expect(location(tester), Routes.manualQuiz);
      expect(find.byType(ManualQuizEditorScreen), findsOneWidget);
    });

    testWidgets('one Talon reads "1 Talon"', (tester) async {
      expect(NotEnoughTalonsScreen.balanceOf(1), '1 Talon');
      expect(
        NotEnoughTalonsScreen.bodyOf(CreateTool.flashcards),
        'This deck costs 1 Talon. Earn more credits or use the free manual '
        'editor.',
      );
    });

    testWidgets('a balance that fails to load retries', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: Routes.quizShort,
        overrides: [
          walletProvider.overrideWith((ref) async {
            if (++calls == 1) throw Exception('offline');
            return const Wallet(talons: 1);
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, 'Try again');
      expect(find.text('1 Talon'), findsOneWidget);
    });
  });

  group('CP10 Generation interrupted', () {
    testWidgets("a tool's page: geometry and the actions", (tester) async {
      await pumpHome(
        tester,
        location: Routes.createFlashcards,
        overrides: [
          createRepositoryProvider.overrideWithValue(_FailingDecks()),
        ],
      );
      await _tap(tester, 'Generate flashcards');
      expect(find.byType(GenerationInterruptedPage), findsOneWidget);
      for (final text in [
        'Generation interrupted',
        'AI CREATION',
        "Couldn't generate your deck",
        "You haven't been charged. Your source and settings are still saved.",
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.talon);
      expect(card.icon, AppIcons.triangleAlert);
      _expectStatusGeometry(tester, rows: 1);
      _expectTwoButtons(tester, 'Try again', 'Edit setup');

      // The bar's Back returns to the setup page.
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.byType(GenerationInterruptedPage), findsNothing);
      expect(location(tester), Routes.createFlashcards);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      final wide = size.width.round();

      testWidgets('CP11 fits $wide wide, large text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(
          tester,
          size: size,
          location: Routes.quizShort,
          overrides: [_broke],
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('CP10 fits $wide wide, large text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(
          tester,
          size: size,
          location: Routes.createFlashcards,
          overrides: [
            createRepositoryProvider.overrideWithValue(_FailingDecks()),
          ],
        );
        await _tap(tester, 'Generate flashcards');
        expect(find.byType(GenerationInterruptedPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
