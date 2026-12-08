/// Shared helpers for the class page tests (CF2–CF6): a router with the
/// destinations the page pushes to, a pinned clock and a scriptable
/// classroom.
library;

import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_classroom_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/classroom.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/presentation/screens/class_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'classes_test_helpers.dart';

/// A Tuesday afternoon: the recap quiz is due tonight.
final classNow = DateTime(2026, 12, 8, 15, 30);

/// A classroom whose posts fail [failures] times, and whose materials and
/// quizzes can be replaced.
class ScriptedClassroom extends FakeClassroomRepository {
  ScriptedClassroom({this.failures = 0, this.materials, this.quizzes})
    : super(FakeConfig.instant, clock: () => classNow);

  int failures;
  final List<ClassMaterial>? materials;
  final List<ClassQuiz>? quizzes;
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

  @override
  Future<List<ClassQuiz>> fetchQuizzes(String classId) =>
      quizzes == null ? super.fetchQuizzes(classId) : Future.value(quizzes);
}

/// Opens [open] over [under] ("/" stands for a page that is not Study, such
/// as Search), or, with [deepLink], starts the app on it.
Future<GoRouter> pumpClassPage(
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
        path: '/study/reader/:materialId/example',
        builder: (_, state) =>
            RouteStub('example ${state.pathParameters['materialId']}'),
      ),
      GoRoute(
        path: '/study/tool/:tool',
        builder: (_, state) =>
            RouteStub('tool ${state.pathParameters['tool']}'),
      ),
      GoRoute(
        path: Routes.downloads,
        builder: (_, _) => const RouteStub('downloads'),
      ),
      GoRoute(
        path: '/play/assigned/:quizId',
        builder: (_, state) =>
            RouteStub('assigned ${state.pathParameters['quizId']}'),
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
        clockProvider.overrideWithValue(() => classNow),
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

/// [m] without a reader page (its `studyMaterialId` dropped).
ClassMaterial unlinked(ClassMaterial m) => ClassMaterial(
  id: m.id,
  classId: m.classId,
  week: m.week,
  weekTopic: m.weekTopic,
  title: m.title,
  kind: m.kind,
  pages: m.pages,
  readMinutes: m.readMinutes,
  itemCount: m.itemCount,
  bestPercent: m.bestPercent,
  isNew: m.isNew,
  isRead: m.isRead,
  quizId: m.quizId,
);
