import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_classroom_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/class_samples.dart';
import 'package:classmeet/data/fakes/samples/classroom_samples.dart';
import 'package:classmeet/data/models/classroom.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/class_page_providers.dart';
import 'package:classmeet/features/study/presentation/screens/class_page_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/class_attachment_row.dart';
import 'package:classmeet/features/study/presentation/widgets/class_due_card.dart';
import 'package:classmeet/features/study/presentation/widgets/class_page_header.dart';
import 'package:classmeet/features/study/presentation/widgets/class_post_card.dart';
import 'package:classmeet/features/study/presentation/widgets/class_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_fonts.dart';
import 'classes_test_helpers.dart';

/// A Tuesday afternoon: the recap quiz is due tonight.
final _now = DateTime(2026, 12, 8, 15, 30);

final _ite13 = Routes.classPage('ite13');

/// A classroom whose posts fail [failures] times, and whose materials can be
/// replaced.
class _ScriptedClassroom extends FakeClassroomRepository {
  _ScriptedClassroom({this.failures = 0, this.materials})
    : super(FakeConfig.instant, clock: () => _now);

  int failures;
  final List<ClassMaterial>? materials;
  int postCalls = 0;

  @override
  Future<List<ClassPost>> fetchPosts(String classId) {
    postCalls++;
    if (failures > 0) {
      failures--;
      return Future.error(const RepositoryException('posts down'));
    }
    return super.fetchPosts(classId);
  }

  @override
  Future<List<ClassMaterial>> fetchMaterials(String classId) =>
      materials == null
      ? super.fetchMaterials(classId)
      : Future.value(materials);
}

/// Opens [open] over [under] ("/" stands for a page that is not Study, such
/// as Search), or, with [deepLink], starts the app on it.
Future<GoRouter> _pump(
  WidgetTester tester, {
  String open = '/study/class/ite13',
  String under = '/',
  bool deepLink = false,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: deepLink ? open : under,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const RouteStub('search')),
      GoRoute(path: Routes.study, builder: (_, _) => const RouteStub('study')),
      GoRoute(
        path: '/study/class/:classId',
        builder: (_, state) => ClassPageScreen(
          classId: state.pathParameters['classId']!,
          tab: state.uri.queryParameters['tab'],
        ),
      ),
      GoRoute(
        path: '/study/class/:classId/quiz/:classQuizId',
        builder: (_, state) =>
            RouteStub('class quiz ${state.pathParameters['classQuizId']}'),
      ),
      GoRoute(
        path: '/study/reader/:materialId',
        builder: (_, state) =>
            RouteStub('reader ${state.pathParameters['materialId']}'),
      ),
      GoRoute(
        path: Routes.mistakeBank,
        builder: (_, _) => const RouteStub('mistakes'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        clockProvider.overrideWithValue(() => _now),
        ...overrides,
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
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return router;
}

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byIcon(AppIcons.chevronLeft));
  await tester.pumpAndSettle();
}

/// Scrolls the page to its end, so every block has been built.
Future<void> _scrollToEnd(WidgetTester tester) async {
  await tester.dragUntilVisible(
    find.text(ClassPageScreen.footer),
    find.byType(ListView),
    const Offset(0, -200),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('CF2 class stream', () {
    testWidgets('the header, the tabs and the stream as drawn', (tester) async {
      await _pump(tester);
      for (final text in [
        'ITE13',
        'ITE13 · Introduction to Computing',
        'Prof. Rhea Santos · BSIT 2A',
        'Stream',
        'Materials',
        'Quizzes',
        'People',
        'Due tonight · 11:59 PM',
        '5 items',
        'Recap quiz: Normalization',
        'Start quiz',
        '2h ago',
        'Midterm covers Weeks 1–6. I uploaded a reviewer for normalization '
            'in Materials.',
        'Reviewer: 1NF to 3NF',
        'Teacher reviewer · 12 min read',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      await _scrollToEnd(tester);
      for (final text in [
        'Yesterday',
        'Quiz 3 results are out. Class average is 78%. Review the 3 items '
            'most of you missed.',
        'Review missed items',
        'Only the teacher posts in this class.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Prof. Santos'), findsNWidgets(2));
      expect(find.byType(ClassPostCard), findsNWidgets(2));
    });

    testWidgets('geometry at 428: 20 in, 12 between the blocks', (
      tester,
    ) async {
      await _pump(tester);
      final band = tester.getRect(
        find
            .descendant(
              of: find.byType(ClassPageHeader),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((band.left, band.width, band.height), (20, 388, 80));
      final title = tester.getRect(
        find.text('ITE13 · Introduction to Computing'),
      );
      expect(title.top, band.bottom + 12);
      final subtitle = tester.getRect(find.text('Prof. Rhea Santos · BSIT 2A'));
      expect(subtitle.top, title.bottom + 2);

      final tabs = tester.getRect(find.byType(ClassTabBar));
      expect(tabs.top, subtitle.bottom + 12);
      for (final tab in ClassTab.values) {
        final box = tester.getRect(find.byKey(ClassTabBar.keyOf(tab)));
        expect(box.width, 97, reason: tab.name);
        expect(box.left, 20 + 97.0 * tab.index, reason: tab.name);
        final line = tester.getRect(find.byKey(ClassTabBar.lineKeyOf(tab)));
        expect(line.width, 97, reason: tab.name);
        expect(
          line.height,
          tab == ClassTab.stream
              ? ClassTabBar.selectedLineHeight
              : ClassTabBar.lineHeight,
          reason: tab.name,
        );
      }

      final due = tester.getRect(find.byType(ClassDueCard));
      expect(due.top, tabs.bottom + 12);
      expect((due.left, due.width), (20, 388));
      // Drawn 50: the DS Large button.
      expect(
        tester.getSize(_button('Start quiz')).height,
        AppButtonSize.large.height,
      );
      final post = tester.getRect(find.byType(ClassPostCard).first);
      expect(post.top, due.bottom + 12);
      expect((post.left, post.width), (20, 388));
      expect(
        tester.getSize(
          find
              .descendant(
                of: find.byType(ClassPostCard).first,
                matching: find.byType(Container),
              )
              .at(1),
        ),
        const Size.square(ClassPostCard.avatarSize),
      );
      expect(
        tester.getSize(find.byType(ClassAttachmentRow)).width,
        // The card's 1 outline sits inside its 14 padding (in layout).
        388 - 2 * (1 + 14),
      );
    });

    testWidgets('a tab replaces the page, so Back still leaves it', (
      tester,
    ) async {
      final router = await _pump(tester);
      await _tap(tester, find.byKey(ClassTabBar.keyOf(ClassTab.materials)));
      expect(location(router), Routes.classPage('ite13', tab: 'materials'));
      expect(find.text(ClassPageScreen.laterTitle), findsOneWidget);
      expect(find.byType(ClassDueCard), findsNothing);
      expect(
        tester
            .getSize(find.byKey(ClassTabBar.lineKeyOf(ClassTab.materials)))
            .height,
        ClassTabBar.selectedLineHeight,
      );

      await _tap(tester, find.byKey(ClassTabBar.keyOf(ClassTab.people)));
      expect(location(router), Routes.classPage('ite13', tab: 'people'));
      await _tap(tester, find.byKey(ClassTabBar.keyOf(ClassTab.stream)));
      expect(location(router), _ite13);
      expect(find.byType(ClassDueCard), findsOneWidget);

      await _back(tester);
      expect(location(router), '/');
    });

    testWidgets('a tab in the URL opens on it; an unknown one on Stream', (
      tester,
    ) async {
      await _pump(tester, open: Routes.classPage('ite13', tab: 'quizzes'));
      expect(find.text(ClassPageScreen.laterTitle), findsOneWidget);
      expect(
        tester
            .getSize(find.byKey(ClassTabBar.lineKeyOf(ClassTab.quizzes)))
            .height,
        ClassTabBar.selectedLineHeight,
      );

      await _pump(tester, open: '/study/class/ite13?tab=nope');
      expect(find.byType(ClassDueCard), findsOneWidget);
    });

    testWidgets('Start quiz opens the assigned quiz (CF5)', (tester) async {
      final router = await _pump(tester);
      await _tap(tester, _button('Start quiz'));
      expect(location(router), Routes.classQuiz('ite13', ite13RecapQuizId));
      expect(find.text('stub: class quiz $ite13RecapQuizId'), findsOneWidget);
    });

    testWidgets('Review missed items opens the Mistake Bank (127)', (
      tester,
    ) async {
      final router = await _pump(tester);
      await _tap(tester, find.text('Review missed items'));
      expect(location(router), Routes.mistakeBank);
    });

    testWidgets('an attachment without a reader page opens Materials', (
      tester,
    ) async {
      final router = await _pump(tester);
      await _tap(tester, find.byType(ClassAttachmentRow));
      expect(location(router), Routes.classPage('ite13', tab: 'materials'));
    });

    testWidgets('an attachment with a reader page opens it there', (
      tester,
    ) async {
      final materials = [
        for (final m in ite13Materials)
          m.id == ite13ReviewerId ? m.copyWith(studyMaterialId: 'week-1') : m,
      ];
      final router = await _pump(
        tester,
        overrides: [
          classroomRepositoryProvider.overrideWithValue(
            _ScriptedClassroom(materials: materials),
          ),
        ],
      );
      await _tap(tester, find.byType(ClassAttachmentRow));
      expect(location(router), Routes.reader('week-1'));
    });

    group('Back', () {
      testWidgets('over another page pops to it', (tester) async {
        final router = await _pump(tester);
        await _back(tester);
        expect(location(router), '/');
      });

      testWidgets('over Study lands on My Classes', (tester) async {
        final router = await _pump(tester, under: Routes.study);
        await _back(tester);
        expect(location(router), Routes.studyClasses);
      });

      testWidgets('from a deep link lands on My Classes', (tester) async {
        final router = await _pump(tester, deepLink: true);
        await _back(tester);
        expect(location(router), Routes.studyClasses);
      });
    });
  });

  group('CF2 states', () {
    testWidgets('loads behind a loader', (tester) async {
      await _pump(
        tester,
        config: const FakeConfig(latency: Duration(seconds: 2)),
        settle: false,
      );
      expect(find.byType(AppLoader), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(ClassDueCard), findsOneWidget);
    });

    testWidgets('empty: no posts and no quiz due (GAP-60)', (tester) async {
      await _pump(tester, config: emptyConfig);
      expect(find.text('ITE13 · Introduction to Computing'), findsOneWidget);
      expect(find.byType(ClassDueCard), findsNothing);
      expect(find.byType(ClassPostCard), findsNothing);
      expect(find.text(ClassPageScreen.emptyStreamTitle), findsOneWidget);
      expect(find.text(ClassPageScreen.emptyStreamMessage), findsOneWidget);
      expect(find.text(ClassPageScreen.footer), findsOneWidget);
    });

    testWidgets('error: the page retries as a whole', (tester) async {
      await _pump(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(ClassTabBar), findsNothing);
    });

    testWidgets('a failing stream keeps the header and retries alone', (
      tester,
    ) async {
      final classroom = _ScriptedClassroom(failures: 1);
      await _pump(
        tester,
        overrides: [classroomRepositoryProvider.overrideWithValue(classroom)],
      );
      expect(find.text('ITE13 · Introduction to Computing'), findsOneWidget);
      expect(find.byType(ClassTabBar), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(ClassPostCard), findsNothing);

      await _tap(tester, find.text('Try again'));
      expect(classroom.postCalls, 2);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(ClassPostCard), findsNWidgets(2));
    });

    testWidgets('an unknown class shows the error state', (tester) async {
      await _pump(tester, open: Routes.classPage('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('a class without designed content: the welcome post (GAP-58)', (
      tester,
    ) async {
      await _pump(tester, open: Routes.classPage('csc126'));
      expect(
        find.text('CSC126 · Visual Computing Fundamentals'),
        findsOneWidget,
      );
      expect(find.byType(ClassDueCard), findsNothing);
      expect(find.text('Prof. Bete'), findsOneWidget);
      expect(find.text('3 days ago'), findsOneWidget);
      expect(
        find.text(
          'Welcome to Visual Computing Fundamentals! Materials and quizzes '
          'show up here as the term goes on.',
        ),
        findsOneWidget,
      );
      expect(find.byType(EmptyState), findsNothing);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(320, 640), 1.3),
    ]) {
      testWidgets('fits at ${size.width.toInt()} × $scale', (tester) async {
        await _pump(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        for (final tab in ClassTab.values) {
          final box = tester.getRect(find.byKey(ClassTabBar.keyOf(tab)));
          expect(box.width, (size.width - 40) / 4, reason: tab.name);
        }
        await _scrollToEnd(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('logic', () {
    test('ClassTab.of reads ?tab=, defaulting to Stream', () {
      expect(ClassTab.of('people'), ClassTab.people);
      expect(ClassTab.of('nope'), ClassTab.stream);
      expect(ClassTab.of(null), ClassTab.stream);
    });

    test('the quiz due tonight: to do, due later today', () {
      final quizzes = ite13Quizzes(_now);
      expect(dueTonightOf(quizzes, _now)?.id, ite13RecapQuizId);

      final late = DateTime(2026, 12, 8, 23, 59, 30);
      expect(dueTonightOf(ite13Quizzes(late), late), isNull);

      final done = [
        for (final q in quizzes) q.copyWith(status: ClassQuizStatus.done),
      ];
      expect(dueTonightOf(done, _now), isNull);
      // Quiz 4 is due on Friday, not tonight.
      expect(dueTonightOf(quizzes.skip(1).toList(), _now), isNull);
    });

    test('attachment captions per kind', () {
      String caption(String id) => ClassAttachmentRow.captionOf(
        ite13Materials.firstWhere((m) => m.id == id),
      );
      expect(caption('ite13-slides-normalization'), 'PDF · 24 pages');
      expect(caption('ite13-slides-er'), 'PDF · 31 pages · Read');
      expect(caption(ite13ReviewerId), 'Teacher reviewer · 12 min read');
      expect(caption('ite13-practice-cardinality'), startsWith('10 items'));
    });

    test('the header line drops a missing section', () {
      expect(
        ClassPageHeader.subtitleOf(sampleClasses.first),
        'Prof. Rhea Santos · BSIT 2A',
      );
      expect(ClassPageHeader.subtitleOf(sampleClasses[1]), 'Prof. Joshua Bete');
    });
  });
}
