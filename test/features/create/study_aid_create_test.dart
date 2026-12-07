import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_create_repository.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/presentation/screens/ai_tool_setup_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/generation_interrupted_page.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_summary_screen.dart';
import 'package:classmeet/features/study/presentation/screens/worked_example_screen.dart';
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

  final tools = <CreateTool>[];

  @override
  Future<void> generateStudyAid(
    CreateTool tool, {
    required String sourceMaterialId,
  }) async {
    tools.add(tool);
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

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byIcon(AppIcons.chevronLeft));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('CP8 Step-by-step explanation', () {
    testWidgets('the copy, the source, the topic and the cost', (tester) async {
      await pumpHome(tester, location: Routes.createExplain);
      expect(find.byType(AiToolSetupScreen), findsOneWidget);
      for (final text in [
        'Step-by-step explanation',
        'AI CREATION · 1 TALON',
        'Explain a topic',
        'Choose a topic from your material and break it into smaller steps.',
        'Generate explanation',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(_rows(tester), [
        ('Source material', 'ITE13 · Week 1: Computer Basics'),
        ('Selected topic', 'Input, processing, and output'),
        ('Cost', '1 Talon · 24 available'),
      ]);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: Routes.createExplain);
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

    testWidgets('Generate spends a Talon and opens the worked example', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createExplain);
      await _tap(tester, 'Generate explanation');
      expect(location(tester), Routes.readerExample('week-1'));
      expect(find.byType(WorkedExampleScreen), findsOneWidget);
      expect(find.text('From keystroke to screen'), findsOneWidget);

      // Back returns to the reviewer's reader.
      await _back(tester);
      expect(location(tester), Routes.reader('week-1'));
      expect(find.byType(ReaderScreen), findsOneWidget);

      router(tester).go(Routes.createExplain);
      await tester.pumpAndSettle();
      expect(find.text('1 Talon · 23 available'), findsOneWidget);
    });

    testWidgets('not enough Talons: Generate opens Not enough Talons', (
      tester,
    ) async {
      await pumpHome(
        tester,
        location: Routes.createExplain,
        overrides: [walletProvider.overrideWith((ref) async => const Wallet())],
      );
      await _tap(tester, 'Generate explanation');
      expect(location(tester), Routes.talonsShort(Routes.createExplain));
      expect(
        find.text(
          'This explanation costs 1 Talon. Earn more credits or use the free '
          'manual editor.',
        ),
        findsOneWidget,
      );
      await _back(tester);
      expect(location(tester), Routes.createExplain);
    });
  });

  group('CP9 Create reading summary', () {
    testWidgets('the copy, the source, the length and free today', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.createReadingSummary);
      expect(find.byType(AiToolSetupScreen), findsOneWidget);
      for (final text in [
        'Create reading summary',
        'AI CREATION · FREE TODAY',
        'Summarize a reading',
        'Turn your reviewer into a short list of key points.',
        'Generate summary',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(_rows(tester), [
        ('Source material', 'ITE13 · Week 1: Computer Basics'),
        ('Length', 'Short · Three key takeaways'),
        ('Cost', 'Free today'),
      ]);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: Routes.createReadingSummary);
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

    testWidgets('Generate is free and opens the summary', (tester) async {
      await pumpHome(tester, location: Routes.createReadingSummary);
      await _tap(tester, 'Generate summary');
      expect(location(tester), Routes.readerSummary('week-1'));
      expect(find.byType(ReaderSummaryScreen), findsOneWidget);

      await _tap(tester, ReaderSummaryScreen.backLabel);
      expect(location(tester), Routes.reader('week-1'));

      router(tester).go(Routes.createExplain);
      await tester.pumpAndSettle();
      expect(find.text('1 Talon · 24 available'), findsOneWidget);
    });

    testWidgets('free even with no Talons', (tester) async {
      await pumpHome(
        tester,
        location: Routes.createReadingSummary,
        overrides: [walletProvider.overrideWith((ref) async => const Wallet())],
      );
      await _tap(tester, 'Generate summary');
      expect(location(tester), Routes.readerSummary('week-1'));
    });
  });

  testWidgets('a failed run says so on either page', (tester) async {
    final create = _FailingAids();
    await pumpHome(
      tester,
      location: Routes.createExplain,
      overrides: [createRepositoryProvider.overrideWithValue(create)],
    );
    await _tap(tester, 'Generate explanation');
    expect(location(tester), Routes.createExplain);
    expect(find.text("Couldn't generate your explanation"), findsOneWidget);
    expect(_rows(tester), [
      ('Week 1: Computer Basics', 'Input, processing, and output'),
    ]);
    await _tap(tester, GenerationInterruptedPage.editSetupLabel);

    router(tester).go(Routes.createReadingSummary);
    await tester.pumpAndSettle();
    await _tap(tester, 'Generate summary');
    expect(location(tester), Routes.createReadingSummary);
    expect(find.text("Couldn't generate your summary"), findsOneWidget);
    expect(
      find.text(GenerationInterruptedPage.bodyOf(CreateTool.readingSummaries)),
      findsOneWidget,
    );
    expect(create.tools, [CreateTool.stepByStep, CreateTool.readingSummaries]);
  });

  testWidgets('no reviewers: both pages say to add one', (tester) async {
    await pumpHome(tester, config: emptyConfig, location: Routes.createExplain);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(_button(tester, 'Generate explanation').onPressed, isNull);
    router(tester).go(Routes.createReadingSummary);
    await tester.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(_button(tester, 'Generate summary').onPressed, isNull);
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('CP8 and CP9 fit ${size.width.round()} wide, large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: Routes.createExplain);
        expect(tester.takeException(), isNull, reason: 'CP8');
        router(tester).go(Routes.createReadingSummary);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'CP9');
      });
    }
  });
}
