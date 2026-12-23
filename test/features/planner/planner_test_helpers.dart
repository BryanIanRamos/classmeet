/// Shared helpers for the planner tests (AP6–AP8): a router with the
/// destinations the planner opens, a pinned clock and a scriptable
/// repository.
library;

import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/format/dates.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_study_plan_repository.dart';
import 'package:classmeet/data/models/planner.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/data/repositories/study_plan_repository.dart';
import 'package:classmeet/features/planner/presentation/screens/add_exam_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/deadlines_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/exam_plan_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/learning_progress_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/study_planner_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/topic_mastery_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/weekly_recap_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../study/classes_test_helpers.dart';

/// A Thursday morning, like the designs' "today" (AP8: the DS midterm is
/// next Tuesday).
final plannerNow = DateTime(2026, 11, 26, 9, 41);

/// A planner whose items fail [failures] times, whose saves and ticks can
/// fail, whose subjects can be replaced, and whose today can be all done.
/// It records the last draft it was sent.
class ScriptedPlan extends FakeStudyPlanRepository {
  ScriptedPlan({
    FakeConfig config = FakeConfig.instant,
    this.failures = 0,
    this.failSaves = false,
    this.subjects,
    this.allDoneToday = false,
    this.failTicks = false,
  }) : super(config, clock: () => plannerNow);

  int failures;
  bool failSaves;
  final List<PlanSubject>? subjects;
  final bool allDoneToday;
  bool failTicks;
  ExamDraft? lastDraft;

  @override
  Future<List<PlannerItem>> fetchPlannerItems() {
    if (failures > 0) {
      failures--;
      return Future.error(const RepositoryException('planner down'));
    }
    return super.fetchPlannerItems();
  }

  @override
  Future<List<PlanSubject>> fetchSubjects() =>
      subjects == null ? super.fetchSubjects() : Future.value(subjects);

  @override
  Future<PlannedExam> addExam(ExamDraft draft) {
    lastDraft = draft;
    if (failSaves) return Future.error(const RepositoryException('save down'));
    return super.addExam(draft);
  }

  @override
  Future<PlannedTask> setTaskDone(String taskId, {required bool done}) {
    if (failTicks) return Future.error(const RepositoryException('tick down'));
    return super.setTaskDone(taskId, done: done);
  }

  @override
  Future<PlannedProject> setProjectTaskDone(
    String projectId,
    String taskId, {
    required bool done,
  }) {
    if (failTicks) return Future.error(const RepositoryException('tick down'));
    return super.setProjectTaskDone(projectId, taskId, done: done);
  }

  @override
  Future<List<PlanDay>> fetchWeek(DateTime day) async {
    final week = await super.fetchWeek(day);
    if (!allDoneToday) return week;
    return [
      for (final d in week)
        sameDay(d.date, plannerNow)
            ? d.copyWith(
                tasks: [for (final t in d.tasks) t.copyWith(done: true)],
              )
            : d,
    ];
  }
}

/// Opens [open] over a Home stub, or, with [deepLink], starts the app on it.
/// The exam plan (AP8) is a stub unless [realPlan].
Future<GoRouter> pumpPlanner(
  WidgetTester tester, {
  String open = Routes.studyPlan,
  bool deepLink = false,
  bool realPlan = false,
  StudyPlanRepository? repo,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  double textScale = 1,
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: deepLink ? open : Routes.home,
    routes: [
      GoRoute(path: Routes.home, builder: (_, _) => const RouteStub('home')),
      GoRoute(
        path: Routes.studyPlan,
        builder: (_, _) => const StudyPlannerScreen(),
      ),
      GoRoute(path: Routes.addExam, builder: (_, _) => const AddExamScreen()),
      GoRoute(
        path: '/home/study-plan/exam/:examId',
        builder: (_, state) => realPlan
            ? ExamPlanScreen(examId: state.pathParameters['examId']!)
            : RouteStub('plan ${state.pathParameters['examId']}'),
      ),
      GoRoute(
        path: Routes.learningProgress,
        builder: (_, _) => const LearningProgressScreen(),
      ),
      GoRoute(
        path: '/home/progress/mastery/:subjectId',
        builder: (_, state) =>
            TopicMasteryScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(
        path: Routes.weeklyRecap,
        builder: (_, _) => const WeeklyRecapScreen(),
      ),
      GoRoute(
        path: Routes.deadlines,
        builder: (_, _) => const DeadlinesScreen(),
      ),
      GoRoute(
        path: '/study/flashcards/:deckId',
        builder: (_, state) =>
            RouteStub('flashcards ${state.pathParameters['deckId']}'),
      ),
      GoRoute(
        path: '/study/reader/:materialId',
        builder: (_, state) =>
            RouteStub('reader ${state.pathParameters['materialId']}'),
      ),
      GoRoute(
        path: '/study/tool/:tool',
        builder: (_, state) =>
            RouteStub('tool ${state.pathParameters['tool']}'),
      ),
      GoRoute(path: Routes.study, builder: (_, _) => const RouteStub('study')),
      GoRoute(path: Routes.play, builder: (_, _) => const RouteStub('play')),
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
        clockProvider.overrideWithValue(() => plannerNow),
        studyPlanRepositoryProvider.overrideWithValue(
          repo ?? ScriptedPlan(config: config),
        ),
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

/// The stub page named [name] is showing.
Finder stubOf(String name) => find.text('stub: $name');
