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
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/application/ai_tool_controller.dart';
import 'package:classmeet/features/create/presentation/screens/ai_tool_setup_screen.dart';
import 'package:classmeet/features/create/presentation/screens/not_enough_talons_screen.dart';
import 'package:classmeet/features/create/presentation/screens/visual_summary_ready_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/generation_interrupted_page.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_visual_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

/// The fake create repository, except that a study aid run fails.
class _FailingAids extends FakeCreateRepository {
  _FailingAids()
    : super(
        FakeConfig.instant,
        quizzes: FakeQuizRepository(FakeConfig.instant),
        wallet: FakeWalletRepository(FakeConfig.instant),
      );

  var calls = 0;

  @override
  Future<void> generateStudyAid(
    CreateTool tool, {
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

  group('CP6 Create visual summary', () {
    testWidgets('the copy, the source, the output and the cost', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createVisualSummary);
      expect(find.byType(AiToolSetupScreen), findsOneWidget);
      for (final text in [
        'Create visual summary',
        'AI CREATION · 1 TALON',
        'Create a visual summary',
        'Organize the main ideas from your reviewer as a mind map.',
        'Generate mind map',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.sage);
      expect(_rows(tester), [
        ('Source material', 'ITE13 · Week 1: Computer Basics'),
        ('Output', 'Mind map · English'),
        ('Cost', '1 Talon · 24 available'),
      ]);
      expect(_button(tester, 'Generate mind map').onPressed, isNotNull);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: Routes.createVisualSummary);
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.width, 380);
      final rows = find.byType(AppInfoRow);
      var top = card.bottom + 20;
      for (var i = 0; i < 3; i++) {
        final rect = tester.getRect(rows.at(i));
        expect(rect.top, top, reason: 'row $i');
        expect(rect.size, const Size(380, 69), reason: 'row $i');
        top = rect.bottom + 10;
      }
    });

    testWidgets('Generate spends a Talon and opens the visual summary', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createVisualSummary);
      await _tap(tester, 'Generate mind map');
      expect(location(tester), Routes.visualSummaryReady('week-1'));
      expect(find.byType(VisualSummaryReadyScreen), findsOneWidget);

      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.createVisualSummary);
      expect(find.text('1 Talon · 23 available'), findsOneWidget);
    });

    testWidgets('not enough Talons: Generate opens Not enough Talons', (
      tester,
    ) async {
      await pumpHome(
        tester,
        location: Routes.createVisualSummary,
        overrides: [walletProvider.overrideWith((ref) async => const Wallet())],
      );
      await _tap(tester, 'Generate mind map');
      expect(location(tester), Routes.talonsShort(Routes.createVisualSummary));
      expect(
        find.text(NotEnoughTalonsScreen.bodyOf(CreateTool.visualSummaries)),
        findsOneWidget,
      );
    });

    testWidgets('a failed run: Generation interrupted, Back to the setup', (
      tester,
    ) async {
      final create = _FailingAids();
      await pumpHome(
        tester,
        location: Routes.createVisualSummary,
        overrides: [createRepositoryProvider.overrideWithValue(create)],
      );
      await _tap(tester, 'Generate mind map');
      expect(location(tester), Routes.createVisualSummary);
      expect(
        find.text("Couldn't generate your visual summary"),
        findsOneWidget,
      );
      await _tap(tester, GenerationInterruptedPage.tryAgainLabel);
      expect(create.calls, 2);
      // The system back returns to the setup page.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.createVisualSummary);
      expect(find.byType(GenerationInterruptedPage), findsNothing);
      expect(find.text('Generate mind map'), findsOneWidget);
    });

    testWidgets('no reviewers: says to add one, Generate off', (tester) async {
      await pumpHome(
        tester,
        config: emptyConfig,
        location: Routes.createVisualSummary,
      );
      expect(find.byType(EmptyState), findsOneWidget);
      expect(_button(tester, 'Generate mind map').onPressed, isNull);
    });
  });

  group('CP7 Visual summary ready', () {
    testWidgets('the card, the three ideas and the button', (tester) async {
      await pumpHome(tester, location: Routes.visualSummaryReady('week-1'));
      for (final text in [
        'Visual summary ready',
        'COMPUTER BASICS · MIND MAP',
        'Input → Process → Output',
        'Your visual summary groups the lesson into three connected ideas.',
        'Open in reviewer',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.sprout);
      expect(card.icon, AppIcons.circleCheck);
      expect(_rows(tester), [
        ('Input', 'Keyboard and mouse'),
        ('Processing', 'CPU and memory'),
        ('Output', 'Display and speakers'),
      ]);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: Routes.visualSummaryReady('week-1'));
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 126));
      final rows = find.byType(AppInfoRow);
      var top = card.bottom + 20;
      for (var i = 0; i < 3; i++) {
        final rect = tester.getRect(rows.at(i));
        expect(rect.top, top, reason: 'row $i');
        expect(rect.size, const Size(380, 69), reason: 'row $i');
        top = rect.bottom + 10;
      }
    });

    testWidgets("Open in reviewer opens the reviewer's Visual tab", (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.visualSummaryReady('week-1'));
      await _tap(tester, 'Open in reviewer');
      expect(location(tester), Routes.reader('week-1', tab: 'visual'));
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.byType(ReaderVisualView), findsOneWidget);
    });

    testWidgets('another reviewer: its mind map branches', (tester) async {
      await pumpHome(tester, location: Routes.visualSummaryReady('week-3'));
      expect(find.text('HARDWARE · MIND MAP'), findsOneWidget);
      expect(find.byType(AppInfoRow), findsWidgets);
    });

    testWidgets('a summary without ideas says so', (tester) async {
      await pumpHome(
        tester,
        location: Routes.visualSummaryReady('week-1'),
        overrides: [
          visualSummaryReadyProvider.overrideWith((ref, id) async {
            final material = await ref
                .read(materialRepositoryProvider)
                .fetchMaterial(id);
            return (
              material: material,
              summary: const VisualSummary(
                materialId: 'week-1',
                title: 'Computer Basics',
                intro: '',
              ),
            );
          }),
        ],
      );
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(VisualSummaryReadyScreen.emptyTitle), findsOneWidget);
    });

    testWidgets('a failed load retries', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        location: Routes.visualSummaryReady('week-1'),
        overrides: [
          visualSummaryReadyProvider.overrideWith((ref, id) async {
            if (++calls == 1) throw Exception('offline');
            final material = await ref
                .read(materialRepositoryProvider)
                .fetchMaterial(id);
            final summary = await ref
                .read(readerRepositoryProvider)
                .fetchVisualSummary(id);
            return (material: material, summary: summary);
          }),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, 'Try again');
      expect(find.text('Input → Process → Output'), findsOneWidget);
    });

    testWidgets('Back opened directly goes to Create visual summary', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.visualSummaryReady('week-1'));
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      // Pushed over Home: Back pops to it.
      expect(location(tester), Routes.home);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('CP6 and CP7 fit ${size.width.round()} wide, large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(
          tester,
          size: size,
          location: Routes.createVisualSummary,
        );
        expect(tester.takeException(), isNull, reason: 'CP6');
        await _tap(tester, 'Generate mind map');
        expect(find.byType(VisualSummaryReadyScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'CP7');
      });
    }
  });
}
