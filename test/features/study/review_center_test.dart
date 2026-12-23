import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_review_center_repository.dart';
import 'package:classmeet/data/models/review_center.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/review_center_providers.dart';
import 'package:classmeet/features/study/presentation/screens/review_center_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/class_tab_bar.dart';
import 'package:classmeet/features/study/presentation/widgets/review_center_header.dart';
import 'package:classmeet/features/study/presentation/widgets/review_mock_exam_card.dart';
import 'package:classmeet/features/study/presentation/widgets/review_program_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'classes_test_helpers.dart' show RouteStub, location;

const _center = 'cpa-review-butuan';
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

/// A Tuesday afternoon: the mock exam is on Saturday, Dec 12.
final _now = DateTime(2026, 12, 8, 15, 30);

/// A review center repository whose center fails [failures] times and whose
/// reminder changes fail while [reminderFails] is set.
class _Scripted extends FakeReviewCenterRepository {
  _Scripted({this.failures = 0, this.reminderFails = false})
    : super(FakeConfig.instant, clock: () => _now);

  int failures;
  bool reminderFails;
  int reminderCalls = 0;

  @override
  Future<ReviewCenter> fetchReviewCenter(String centerId) {
    if (failures > 0) {
      failures--;
      return Future.error(const RepositoryException('center down'));
    }
    return super.fetchReviewCenter(centerId);
  }

  @override
  Future<ReviewMockExam> setMockExamReminder(
    String centerId,
    String examId, {
    required bool on,
  }) {
    reminderCalls++;
    if (reminderFails) {
      return Future.error(const RepositoryException('reminder down'));
    }
    return super.setMockExamReminder(centerId, examId, on: on);
  }
}

/// Opens CF7 over a stand-in page, or with [deepLink] starts the app on it.
Future<GoRouter> _pump(
  WidgetTester tester, {
  bool deepLink = false,
  FakeConfig config = FakeConfig.instant,
  _Scripted? repo,
  Size size = const Size(428, 926),
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final open = Routes.reviewCenter(_center);
  final router = GoRouter(
    initialLocation: deepLink ? open : '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const RouteStub('classes')),
      GoRoute(path: Routes.study, builder: (_, _) => const RouteStub('study')),
      GoRoute(
        path: '/study/review-center/:centerId',
        builder: (_, state) =>
            ReviewCenterScreen(centerId: state.pathParameters['centerId']!),
        routes: [
          GoRoute(
            path: 'coverage',
            builder: (_, _) => const RouteStub('coverage'),
          ),
          GoRoute(
            path: 'program/:programId',
            builder: (_, state) =>
                RouteStub('program ${state.pathParameters['programId']}'),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        clockProvider.overrideWithValue(() => _now),
        if (repo != null)
          reviewCenterRepositoryProvider.overrideWithValue(repo),
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  if (!deepLink) {
    await tester.pumpAndSettle();
    router.push<void>(open).ignore();
  }
  await tester.pumpAndSettle();
  return router;
}

Finder get _reminder => find.byKey(ReviewMockExamCard.reminderKey);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('default', () {
    testWidgets('the design copy: header, tiles, tabs, programs, next exam', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Review center'), findsOneWidget);
      expect(find.text('CPA Review Butuan'), findsOneWidget);
      expect(
        find.text('Organization · Batch 2027 · May board exam'),
        findsOneWidget,
      );
      expect(find.text('Verified'), findsOneWidget);
      for (final text in [
        '214',
        'Days to board',
        '2 of 6',
        'Mock exams',
        '58%',
        'Readiness',
      ]) {
        expect(
          find.descendant(
            of: find.byType(ReviewCenterHeader),
            matching: find.text(text),
          ),
          findsOneWidget,
          reason: text,
        );
      }
      for (final tab in ['Programs', 'Schedule', 'News']) {
        expect(find.text(tab), findsOneWidget, reason: tab);
      }
      expect(find.text('FAR · Financial Accounting'), findsOneWidget);
      expect(
        find.text('Prof. Dela Peña · 12 modules · 40% done'),
        findsOneWidget,
      );
      expect(find.text('AFAR · Advanced Accounting'), findsOneWidget);
      expect(
        find.text('Prof. Villanueva · 10 modules · 15% done'),
        findsOneWidget,
      );
      expect(find.text('Taxation'), findsOneWidget);
      expect(find.text('Prof. Uy · 8 modules · Not started'), findsOneWidget);
      expect(find.text('Next: Mock board exam 2'), findsOneWidget);
      expect(
        find.text('Sat, Dec 12 · 8:00 AM · On-site or in the app · 100 items'),
        findsOneWidget,
      );
      expect(find.text('Set reminder'), findsOneWidget);
      expect(find.text('View coverage'), findsOneWidget);
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('lays out as the design does at 428', (tester) async {
      await _pump(tester);
      final header = tester.getRect(find.byType(ReviewCenterHeader));
      expect(header.left, 20);
      expect(header.width, 388);
      final band = find.descendant(
        of: find.byType(ReviewCenterHeader),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.constraints?.maxHeight == ReviewCenterHeader.bandHeight,
        ),
      );
      expect(tester.getSize(band).height, 80);

      // Three equal tiles, 10 apart.
      final tiles = find.descendant(
        of: find.byType(ReviewCenterHeader),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).color == AppColors.grey50 &&
              (w.decoration! as BoxDecoration).borderRadius ==
                  BorderRadius.circular(16),
        ),
      );
      expect(tiles, findsNWidgets(3));
      final rects = [for (var i = 0; i < 3; i++) tester.getRect(tiles.at(i))];
      expect(rects[0].width, closeTo(rects[1].width, 0.01));
      expect(rects[1].left - rects[0].right, closeTo(10, 0.01));
      expect(rects[2].right, closeTo(408, 0.01));

      // Program rows: 44 tiles, at least 60 tall.
      final row = find.byKey(ReviewCenterScreen.programKeyOf('far'));
      expect(tester.getSize(row).height, greaterThanOrEqualTo(60));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the program glyphs: a person for lectures, a book for '
        'modules', (tester) async {
      await _pump(tester);
      Icon iconOf(String id) => tester.widget<Icon>(
        find
            .descendant(
              of: find.byKey(ReviewCenterScreen.programKeyOf(id)),
              matching: find.byType(Icon),
            )
            .first,
      );
      expect(iconOf('far').icon, iconOf('afar').icon);
      expect(iconOf('tax').icon, isNot(iconOf('far').icon));
    });
  });

  group('tabs', () {
    testWidgets('Programs is selected; another tab says Coming soon', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        tester
            .getSize(
              find.byKey(ClassTabBar.lineKeyOf(ReviewCenterTab.programs)),
            )
            .height,
        ClassTabBar.selectedLineHeight,
      );
      await _tap(tester, find.byKey(ClassTabBar.keyOf(ReviewCenterTab.news)));
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.byType(ReviewProgramRow), findsNothing);
      expect(find.byType(ReviewMockExamCard), findsNothing);
      // The header stays.
      expect(find.text('CPA Review Butuan'), findsOneWidget);

      await _tap(
        tester,
        find.byKey(ClassTabBar.keyOf(ReviewCenterTab.programs)),
      );
      expect(find.byType(ReviewProgramRow), findsNWidgets(3));
      expect(find.byType(EmptyState), findsNothing);
    });

    testWidgets('each later tab shows Coming soon', (tester) async {
      await _pump(tester);
      for (final tab in [
        ReviewCenterTab.schedule,
        ReviewCenterTab.mockExams,
        ReviewCenterTab.news,
      ]) {
        await _tap(tester, find.byKey(ClassTabBar.keyOf(tab)));
        expect(find.text('Coming soon'), findsOneWidget, reason: tab.label);
      }
    });
  });

  group('the reminder', () {
    testWidgets('Set reminder turns into Reminder set, and back', (
      tester,
    ) async {
      final repo = _Scripted();
      await _pump(tester, repo: repo);
      await _tap(tester, _reminder);
      expect(find.text('Reminder set'), findsOneWidget);
      expect(find.text('Set reminder'), findsNothing);
      final saved = await repo.fetchReviewCenter(_center);
      expect(saved.nextMockExam!.reminderSet, isTrue);

      await _tap(tester, _reminder);
      expect(find.text('Set reminder'), findsOneWidget);
      expect(repo.reminderCalls, 2);
      final again = await repo.fetchReviewCenter(_center);
      expect(again.nextMockExam!.reminderSet, isFalse);
    });

    testWidgets('a failed change shows an alert that closes', (tester) async {
      final repo = _Scripted(reminderFails: true);
      await _pump(tester, repo: repo);
      await _tap(tester, _reminder);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text("Couldn't save the reminder"), findsOneWidget);
      expect(find.text('Set reminder'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AppAlert),
          matching: find.byIcon(AppIcons.x),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('a reminder set elsewhere reads Reminder set', (tester) async {
      final repo = _Scripted();
      await repo.setMockExamReminder(_center, 'mock-2', on: true);
      await _pump(tester, repo: repo);
      expect(find.text('Reminder set'), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('a program row opens its page', (tester) async {
      final router = await _pump(tester);
      await _tap(tester, find.byKey(ReviewCenterScreen.programKeyOf('afar')));
      expect(find.text('stub: program afar'), findsOneWidget);
      expect(location(router), Routes.reviewProgram(_center, 'afar'));
    });

    testWidgets('View coverage opens the coverage page', (tester) async {
      final router = await _pump(tester);
      await _tap(tester, find.text('View coverage'));
      expect(find.text('stub: coverage'), findsOneWidget);
      expect(location(router), Routes.reviewCenterCoverage(_center));
    });

    testWidgets('Back pops to the page underneath', (tester) async {
      await _pump(tester);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('stub: classes'), findsOneWidget);
    });

    testWidgets('Back from a deep link lands on My Classes', (tester) async {
      final router = await _pump(tester, deepLink: true);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(router), Routes.studyClasses);
    });
  });

  group('states', () {
    testWidgets('error shows the error state; Try again reloads', (
      tester,
    ) async {
      final repo = _Scripted(failures: 1);
      await _pump(tester, repo: repo);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Review center'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('CPA Review Butuan'), findsOneWidget);
    });

    testWidgets('the error scenario keeps failing', (tester) async {
      await _pump(tester, config: _error);
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an unknown center shows the error state', (tester) async {
      final router = await _pump(tester);
      router.go(Routes.reviewCenter('nope'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
    });
  });

  group('layout', () {
    for (final (size, scale) in const [
      (Size(428, 926), 1.0),
      (Size(360, 800), 1.0),
      (Size(360, 800), 1.3),
      (Size(320, 640), 1.3),
    ]) {
      testWidgets('fits at ${size.width.round()} ×$scale', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('View coverage'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('View coverage'), findsOneWidget);
      });
    }
  });
}
