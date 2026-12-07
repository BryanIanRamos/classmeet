import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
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
import 'package:classmeet/features/create/application/ai_tool_controller.dart';
import 'package:classmeet/features/create/presentation/screens/ai_tool_setup_screen.dart';
import 'package:classmeet/features/create/presentation/screens/flashcards_ready_screen.dart';
import 'package:classmeet/features/create/presentation/screens/not_enough_talons_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/generation_interrupted_page.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:classmeet/features/study/presentation/screens/flashcards_screen.dart';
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

  var calls = 0;

  @override
  Future<FlashcardDeck> generateFlashcards({
    required String sourceMaterialId,
  }) async {
    calls++;
    throw const RepositoryException('offline');
  }
}

List<(String, String?)> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<AppInfoRow>(find.byType(AppInfoRow)))
    (row.title, row.caption),
];

AppButton _button(WidgetTester tester, String label) => tester.widget(
  find.byWidgetPredicate((w) => w is AppButton && w.label == label),
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  test('the eyebrow and cost read the tool and the balance', () {
    expect(
      AiToolSetupScreen.eyebrowOf(CreateTool.flashcards),
      'AI CREATION · 1 TALON',
    );
    expect(
      AiToolSetupScreen.eyebrowOf(CreateTool.readingSummaries),
      'AI CREATION · FREE TODAY',
    );
    expect(
      AiToolSetupScreen.costOf(CreateTool.flashcards, 24),
      '1 Talon · 24 available',
    );
    expect(
      AiToolSetupScreen.costOf(CreateTool.readingSummaries, 24),
      'Free today',
    );
  });

  group('CP4 Create flashcards', () {
    testWidgets('the copy, the source, the deck settings and the cost', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createFlashcards);
      expect(find.byType(AiToolSetupScreen), findsOneWidget);
      for (final text in [
        'AI CREATION · 1 TALON',
        'Turn key terms from a reviewer into study cards.',
        'Generate flashcards',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The bar and the card.
      expect(find.text('Create flashcards'), findsNWidgets(2));
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.tone, card.icon),
        (AppStatusTone.sage, AppIcons.wandSparkles),
      );
      expect(_rows(tester), [
        ('Source material', 'ITE13 · Week 1: Computer Basics'),
        ('Deck settings', '10 cards · English'),
        ('Cost', '1 Talon · 24 available'),
      ]);
      expect(_button(tester, 'Generate flashcards').onPressed, isNotNull);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: Routes.createFlashcards);
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 106));
      final rows = find.byType(AppInfoRow);
      var top = card.bottom + 20;
      for (var i = 0; i < 3; i++) {
        final rect = tester.getRect(rows.at(i));
        expect(rect.top, top, reason: 'row $i');
        expect(rect.size, const Size(380, 69), reason: 'row $i');
        top = rect.bottom + 10;
      }
    });

    testWidgets('Generate makes the deck and opens Flashcards ready', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createFlashcards);
      await _tap(tester, 'Generate flashcards');
      expect(
        location(tester),
        Routes.flashcardsReady('generated-flashcards-1'),
      );
      expect(find.byType(FlashcardsReadyScreen), findsOneWidget);
      for (final text in [
        'Flashcards ready',
        'COMPUTER BASICS · 10 CARDS',
        'Your deck is ready',
        'Use these cards to review the main terms in Week 1.',
        'Back to My Materials',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.tone, card.icon),
        (AppStatusTone.sprout, AppIcons.circleCheck),
      );
      expect(_rows(tester), [
        ('Sample card · CPU', 'The processor that executes instructions.'),
        ('Sample card · RAM', 'Temporary memory for data in use.'),
      ]);
      final rect = tester.getRect(find.byType(AppStatusCard));
      expect(rect.size, const Size(380, 106));
      expect(tester.getSize(find.byType(AppInfoRow).first).height, 69);
    });

    testWidgets('Back from the ready page shows the Talon spent', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createFlashcards);
      await _tap(tester, 'Generate flashcards');
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.createFlashcards);
      expect(find.text('1 Talon · 23 available'), findsOneWidget);
    });

    testWidgets('Back to My Materials, where the deck is studied first', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createFlashcards);
      await _tap(tester, 'Generate flashcards');
      await _tap(tester, 'Back to My Materials');
      expect(location(tester), Routes.study);
      expect(find.text('Computer Basics Flashcards'), findsWidgets);

      router(tester).go(Routes.studyTool('flashcards'));
      await tester.pumpAndSettle();
      expect(find.byType(FlashcardsScreen), findsOneWidget);
      expect(find.text('CPU'), findsOneWidget);
    });

    testWidgets('not enough Talons: Generate opens Not enough Talons', (
      tester,
    ) async {
      await pumpHome(
        tester,
        location: Routes.createFlashcards,
        overrides: [walletProvider.overrideWith((ref) async => const Wallet())],
      );
      expect(find.text('1 Talon · 0 available'), findsOneWidget);
      await _tap(tester, 'Generate flashcards');
      expect(location(tester), Routes.talonsShort(Routes.createFlashcards));
      expect(find.byType(NotEnoughTalonsScreen), findsOneWidget);
      expect(
        find.text(
          'This deck costs 1 Talon. Earn more credits or use the free '
          'manual editor.',
        ),
        findsOneWidget,
      );
      await _tap(tester, NotEnoughTalonsScreen.earnLabel);
      expect(location(tester), Routes.talonCredits);
    });

    testWidgets('a failed run: Generation interrupted, Try again runs again', (
      tester,
    ) async {
      final create = _FailingDecks();
      await pumpHome(
        tester,
        location: Routes.createFlashcards,
        overrides: [createRepositoryProvider.overrideWithValue(create)],
      );
      await _tap(tester, 'Generate flashcards');
      expect(location(tester), Routes.createFlashcards);
      expect(find.byType(GenerationInterruptedPage), findsOneWidget);
      expect(find.text("Couldn't generate your deck"), findsOneWidget);
      expect(_rows(tester), [
        ('Week 1: Computer Basics', '10 cards · English'),
      ]);
      await _tap(tester, GenerationInterruptedPage.tryAgainLabel);
      expect(create.calls, 2);
      await _tap(tester, GenerationInterruptedPage.editSetupLabel);
      expect(find.byType(GenerationInterruptedPage), findsNothing);
      expect(_button(tester, 'Generate flashcards').onPressed, isNotNull);
    });

    testWidgets('no reviewers: says to add one, Generate off', (tester) async {
      await pumpHome(
        tester,
        config: emptyConfig,
        location: Routes.createFlashcards,
      );
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(AiToolSetupScreen.noSourceTitle), findsOneWidget);
      expect(_button(tester, 'Generate flashcards').onPressed, isNull);
    });

    testWidgets('a failed load retries', (tester) async {
      await pumpHome(
        tester,
        config: errorConfig,
        location: Routes.createFlashcards,
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_button(tester, 'Generate flashcards').onPressed, isNull);
    });

    testWidgets('Back returns to where it was opened', (tester) async {
      await pumpHome(tester, location: Routes.createFlashcards);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('CP5 Flashcards ready', () {
    testWidgets('a deck without a week: no week in the line', (tester) async {
      await pumpHome(
        tester,
        location: Routes.flashcardsReady('hardware-flashcards'),
      );
      expect(find.text('COMPUTER HARDWARE · 30 CARDS'), findsOneWidget);
      expect(
        find.text('Use these cards to review the main terms.'),
        findsOneWidget,
      );
      expect(find.byType(AppInfoRow), findsNWidgets(2));
    });

    testWidgets('a failed load retries', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: Routes.flashcardsReady('hardware-flashcards'),
        overrides: [
          flashcardsReadyProvider.overrideWith((ref, id) async {
            if (++calls == 1) throw Exception('offline');
            final deck = await ref
                .read(flashcardRepositoryProvider)
                .fetchDeck(id);
            final material = await ref
                .read(materialRepositoryProvider)
                .fetchMaterial(id);
            return (deck: deck, material: material);
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, 'Try again');
      expect(find.text('Your deck is ready'), findsOneWidget);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('CP4 and CP5 fit ${size.width.round()} wide, large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: Routes.createFlashcards);
        expect(tester.takeException(), isNull, reason: 'CP4');
        await _tap(tester, 'Generate flashcards');
        expect(find.byType(FlashcardsReadyScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'CP5');
      });
    }
  });
}
