import 'package:classmeet/app.dart';
import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/app_router.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/create/presentation/screens/ai_tool_setup_screen.dart';
import 'package:classmeet/features/study/presentation/screens/add_reviewer_screen.dart';
import 'package:classmeet/features/study/presentation/screens/all_materials_screen.dart';
import 'package:classmeet/features/study/presentation/screens/flashcards_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_materials_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

final _now = DateTime(2026, 11, 24, 19, 30);

void main() {
  /// The app on the fakes of [config], opened at [tool]'s page over Study.
  Future<ProviderContainer> pumpTool(
    WidgetTester tester,
    String tool, {
    FakeConfig config = FakeConfig.instant,
    Size size = const Size(428, 926),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
        fakeConfigProvider.overrideWithValue(config),
        clockProvider.overrideWithValue(() => _now),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ClassMeetApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Nested under Study: going there puts Study under it.
    container.read(routerProvider).go(Routes.studyTool(tool));
    await tester.pumpAndSettle();
    return container;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.uri.toString();

  List<(String, String?)> rows(WidgetTester tester) => tester
      .widgetList<AppInfoRow>(find.byType(AppInfoRow))
      .map((r) => (r.title, r.caption))
      .toList();

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  test('words a row', () {
    final m = StudyMaterial(
      id: 'm',
      classId: 'ite13',
      title: 'Computer Basics',
      week: 1,
      kind: MaterialKind.reviewer,
      source: MaterialSource.pdf,
      readDone: 40,
      readTotal: 100,
      createdAt: DateTime(2026, 11, 21),
    );
    expect(YourMaterialsScreen.titleOf(m), 'Week 1: Computer Basics');
    expect(YourMaterialsScreen.captionOf(m, _now), 'ITE13 · 40% read');
    final unread = m.copyWith(readDone: 0);
    expect(
      YourMaterialsScreen.captionOf(unread, _now),
      'ITE13 · Created 3 days ago',
    );
    final mine = StudyMaterial(
      id: 'x',
      title: 'Loose notes',
      kind: MaterialKind.reviewer,
      source: MaterialSource.text,
      createdAt: _now,
    );
    expect(YourMaterialsScreen.titleOf(mine), 'Loose notes');
    expect(YourMaterialsScreen.captionOf(mine, _now), 'Created today');
    expect(
      YourMaterialsScreen.captionOf(m.copyWith(summary: 'ITE13 · IPO'), _now),
      'ITE13 · IPO',
    );
    expect(MaterialToolPage.ofTool('reviewer'), MaterialToolPage.reviewers);
    expect(MaterialToolPage.ofTool('mindMap'), MaterialToolPage.mindMaps);
    expect(MaterialToolPage.ofTool('flashcards'), isNull);
  });

  group('Your reviewers (CS4)', () {
    testWidgets('the design copy and one row per reviewer', (tester) async {
      final container = await pumpTool(tester, 'reviewer');
      expect(location(container), Routes.studyTool('reviewer'));
      expect(find.text('Reviewers'), findsOneWidget);
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.eyebrow, card.title, card.body, card.icon, card.tone),
        (
          'MY MATERIALS',
          'Your reviewers',
          'Pick up a reviewer or bring in your notes.',
          AppIcons.bookOpen,
          AppStatusTone.sage,
        ),
      );
      final reviewers = await container
          .read(materialRepositoryProvider)
          .fetchMaterials(kind: MaterialKind.reviewer);
      expect(rows(tester), hasLength(reviewers.length));
      expect(rows(tester).first, (
        'Week 1: Computer Basics',
        'ITE13 · 40% read',
      ));
      expect(rows(tester)[1].$1, 'Week 2: Number Systems');
      // A row is a link: its title ends in the chevron.
      expect(
        find.text('Week 1: Computer Basics${AppInfoRow.chevron}'),
        findsOneWidget,
      );
      expect(find.text('Add reviewer'), findsOneWidget);
    });

    testWidgets('a row opens the reader; Add reviewer opens 86', (
      tester,
    ) async {
      final container = await pumpTool(tester, 'reviewer');
      await tap(tester, 'Week 1: Computer Basics${AppInfoRow.chevron}');
      expect(location(container), Routes.reader('week-1'));
      expect(find.byType(ReaderScreen), findsOneWidget);

      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      await tap(tester, 'Add reviewer');
      expect(location(container), Routes.addReviewer);
      expect(find.byType(AddReviewerScreen), findsOneWidget);
    });

    testWidgets('back returns to Study', (tester) async {
      final container = await pumpTool(tester, 'reviewer');
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(container), Routes.study);
    });
  });

  group('Your mind maps (CS8)', () {
    testWidgets('the design copy; a row reads the map summary and opens it', (
      tester,
    ) async {
      final container = await pumpTool(tester, 'mindMap');
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.title, card.body, card.icon),
        (
          'Your mind maps',
          'Review concepts and the connections between them.',
          AppIcons.network,
        ),
      );
      expect(rows(tester).take(2), [
        ('OSI Model Mind Map', 'Networking · 7 layers'),
        (
          'Week 1: Computer Basics Mind Map',
          'ITE13 · Input → Process → Output',
        ),
      ]);
      expect(rows(tester), hasLength(3));
      await tap(tester, 'OSI Model Mind Map${AppInfoRow.chevron}');
      expect(location(container), Routes.mindMap('osi-model-mind-map'));
    });

    testWidgets('Create a visual summary opens its Create tool', (
      tester,
    ) async {
      final container = await pumpTool(tester, 'mindMap');
      await tap(tester, 'Create a visual summary');
      expect(location(container), Routes.createVisualSummary);
      expect(find.byType(AiToolSetupScreen), findsOneWidget);
    });
  });

  testWidgets('flashcards open their deck (CS6)', (tester) async {
    await pumpTool(tester, 'flashcards');
    expect(find.byType(FlashcardsScreen), findsOneWidget);
    expect(find.byType(YourMaterialsScreen), findsNothing);
  });

  testWidgets('an unknown tool key lands on All materials', (tester) async {
    await pumpTool(tester, 'nope');
    expect(find.byType(AllMaterialsScreen), findsOneWidget);
    expect(find.byType(ComingSoonScreen), findsNothing);
  });

  group('View all', () {
    testWidgets('a section per kind, See all and the rows', (tester) async {
      final container = await pumpTool(tester, 'all');
      expect(find.byType(AllMaterialsScreen), findsOneWidget);
      expect(find.byType(ComingSoonScreen), findsNothing);
      expect(find.text(AllMaterialsScreen.heading), findsOneWidget);
      final library = await container
          .read(materialRepositoryProvider)
          .fetchMaterials();
      for (final kind in MaterialKind.values) {
        final count = library.where((m) => m.kind == kind).length;
        expect(
          find.byKey(
            AllMaterialsScreen.sectionKeyOf(kind),
            skipOffstage: false,
          ),
          count == 0 ? findsNothing : findsOneWidget,
          reason: kind.name,
        );
      }
      expect(
        find.byType(AppInfoRow, skipOffstage: false),
        findsNWidgets(library.length),
      );

      await tap(tester, AllMaterialsScreen.seeAllLabel);
      expect(location(container), startsWith('/study/'));
      expect(find.byType(AllMaterialsScreen), findsNothing);
    });

    testWidgets('a row opens its material; Create opens Create', (
      tester,
    ) async {
      final container = await pumpTool(tester, 'all');
      await tester.tap(find.byType(AppInfoRow).first);
      await tester.pumpAndSettle();
      expect(find.byType(ReaderScreen), findsOneWidget);
      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      await tap(tester, AllMaterialsScreen.createLabel);
      expect(location(container), Routes.create);
    });

    testWidgets('empty', (tester) async {
      await pumpTool(tester, 'all', config: _empty);
      expect(find.text(AllMaterialsScreen.emptyTitle), findsOneWidget);
    });

    testWidgets('error', (tester) async {
      await pumpTool(tester, 'all', config: _error);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('fits 360 wide with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpTool(tester, 'all', size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('empty: the provisional empty state over the action', (
    tester,
  ) async {
    await pumpTool(tester, 'reviewer', config: _empty);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('No reviewers yet'), findsOneWidget);
    expect(find.text('Add reviewer'), findsOneWidget);
  });

  testWidgets('error: a retryable error state', (tester) async {
    await pumpTool(tester, 'mindMap', config: _error);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.byType(AppInfoRow), findsNothing);
    await tap(tester, 'Try again');
    expect(find.byType(ErrorState), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits 360 wide with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpTool(tester, 'reviewer', size: const Size(360, 640));
    expect(find.byType(AppInfoRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
