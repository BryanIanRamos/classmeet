import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_checkbox.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/learning_progress.dart';
import 'package:classmeet/data/models/planner.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/planner/presentation/screens/add_exam_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/deadlines_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/study_planner_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/weekly_recap_screen.dart';
import 'package:classmeet/features/planner/presentation/widgets/deadline_row.dart';
import 'package:classmeet/features/planner/presentation/widgets/project_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);

class _FlakyRecap extends ScriptedPlan {
  var _failed = false;

  @override
  Future<WeeklyRecap> fetchWeeklyRecap() {
    if (!_failed) {
      _failed = true;
      return Future.error(const RepositoryException('recap down'));
    }
    return super.fetchWeeklyRecap();
  }
}

/// The checkbox inside [row].
bool _ticked(WidgetTester tester, Finder row) => tester
    .widget<AppCheckbox>(
      find.descendant(of: row, matching: find.byType(AppCheckbox)),
    )
    .value!;

Future<void> _scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 100, scrollable: find.byType(Scrollable).first);

void main() {
  group('AP11 Weekly recap', () {
    testWidgets('the week: tiles, improvement, helped and next week', (
      tester,
    ) async {
      await pumpPlanner(tester, open: Routes.weeklyRecap);
      expect(find.text(WeeklyRecapScreen.title), findsOneWidget);
      expect(find.text(WeeklyRecapScreen.heading), findsOneWidget);
      expect(find.text('Nov 20 – Nov 26'), findsOneWidget);
      for (final (value, label) in [
        ('3h 40m', 'Study time'),
        ('186', 'Questions'),
        ('78%', 'Accuracy'),
      ]) {
        expect(find.text(value), findsOneWidget);
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text(WeeklyRecapScreen.improvementLabel), findsOneWidget);
      expect(find.text('Linked lists: 52% → 81%'), findsOneWidget);
      expect(
        find.text('You fixed 9 mistakes from your mistake bank.'),
        findsOneWidget,
      );
      expect(find.text(WeeklyRecapScreen.helpedLabel), findsOneWidget);
      expect(
        find.text('12 classmates studied your DS Week 6 Reviewer'),
        findsOneWidget,
      );
      expect(
        find.text('4 of them said it helped. 31 comments marked helpful.'),
        findsOneWidget,
      );
      expect(find.text(WeeklyRecapScreen.nextWeekTitle), findsOneWidget);
      expect(
        find.text(
          'DS Midterm on Tue, Dec 1 · 3 topics to review (Trees, Graphs, '
          'Hashing)',
        ),
        findsOneWidget,
      );
      expect(find.text(WeeklyRecapScreen.shareLabel), findsOneWidget);
      expect(find.text(WeeklyRecapScreen.shareNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Plan my week opens the planner', (tester) async {
      await pumpPlanner(tester, open: Routes.weeklyRecap);
      await tester.tap(find.text(WeeklyRecapScreen.planLabel));
      await tester.pumpAndSettle();
      expect(find.text(StudyPlannerScreen.title), findsOneWidget);
    });

    testWidgets('sharing copies the recap and says so', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpPlanner(tester, open: Routes.weeklyRecap);
      await tester.tap(find.text(WeeklyRecapScreen.shareLabel));
      await tester.pumpAndSettle();
      expect(
        copied,
        'My week on ClassMeet (Nov 20 – Nov 26): 3h 40m of study, 186 '
        'questions, 78% accuracy. Biggest improvement: Linked lists, 52% → '
        '81%.',
      );
      expect(find.text(WeeklyRecapScreen.copiedNote), findsOneWidget);
      expect(find.text(WeeklyRecapScreen.shareNote), findsNothing);
    });

    testWidgets('a quiet week: nothing to share, nothing next week', (
      tester,
    ) async {
      await pumpPlanner(tester, open: Routes.weeklyRecap, config: _empty);
      expect(find.text(WeeklyRecapScreen.quietTitle), findsOneWidget);
      expect(find.text('Study time'), findsNothing);
      expect(find.text(WeeklyRecapScreen.shareLabel), findsNothing);
      expect(find.text(WeeklyRecapScreen.nothingNextWeek), findsOneWidget);
    });

    testWidgets('an error retries', (tester) async {
      await pumpPlanner(tester, open: Routes.weeklyRecap, repo: _FlakyRecap());
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text(WeeklyRecapScreen.shareLabel), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('3h 40m'), findsOneWidget);
    });

    testWidgets('fits at 360 and with large text', (tester) async {
      await pumpPlanner(
        tester,
        open: Routes.weeklyRecap,
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      await pumpPlanner(
        tester,
        open: Routes.weeklyRecap,
        size: const Size(360, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    test('lines leave out what is zero', () {
      const helped = RecapHelped(classmates: 1, materialTitle: 'Notes');
      expect(
        WeeklyRecapScreen.helpedTitleOf(helped),
        '1 classmate studied '
        'your Notes',
      );
      expect(WeeklyRecapScreen.helpedLineOf(helped), isNull);
      expect(
        WeeklyRecapScreen.helpedLineOf(
          helped.copyWith(classmates: 3, saidHelped: 3, helpfulComments: 1),
        ),
        'All of them said it helped. 1 comment marked helpful.',
      );
      const improvement = RecapImprovement(topic: 'Trees', from: .4, to: .6);
      expect(WeeklyRecapScreen.fixedOf(improvement), isNull);
      expect(
        WeeklyRecapScreen.fixedOf(improvement.copyWith(mistakesFixed: 1)),
        'You fixed 1 mistake from your mistake bank.',
      );
      final exam = PlannedExam(
        id: 'e',
        title: 'GE Math Quiz',
        dueAt: DateTime(2026, 11, 30, 9),
        subjectId: 's',
        type: ExamType.quiz,
      );
      expect(
        WeeklyRecapScreen.nextWeekLineOf(exam),
        'GE Math Quiz on Mon, Nov 30 · on track',
      );
      expect(
        WeeklyRecapScreen.nextWeekLineOf(
          exam.copyWith(topicsToReview: ['Sets']),
        ),
        'GE Math Quiz on Mon, Nov 30 · 1 topic to review (Sets)',
      );
    });
  });

  group('AP12 Deadlines', () {
    final labReport = find.byKey(
      DeadlinesScreen.itemKeyOf('task-ite13-lab-report'),
    );

    testWidgets('this week, the group project and later', (tester) async {
      await pumpPlanner(tester, open: Routes.deadlines);
      expect(find.text(DeadlinesScreen.title), findsOneWidget);
      for (final label in ['All', 'Exams', 'Projects', 'Tasks']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text(DeadlinesScreen.thisWeekTitle), findsOneWidget);
      expect(find.text('ITE 13 Lab report'), findsOneWidget);
      expect(find.text('Due Fri, Nov 27 · 11:59 PM'), findsOneWidget);
      expect(find.text('GE Math problem set 4'), findsOneWidget);
      expect(find.text('Due Sat, Nov 28'), findsOneWidget);
      expect(find.text('DS Midterm'), findsOneWidget);
      expect(find.text('Tue, Dec 1 · 62% ready'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(DeadlinesScreen.itemKeyOf(dsMidtermId)),
          matching: find.text(DeadlineRow.reviewLabel),
        ),
        findsOneWidget,
      );
      expect(find.text('Group project'), findsOneWidget);
      expect(find.text('Library system (ITE 13)'), findsOneWidget);
      expect(find.text('Dec 4'), findsOneWidget);
      expect(find.text('Milestone 2 · 3 of 5 tasks'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      for (final (task, who) in [
        ('ER diagram', 'Ara'),
        ('Login screen', 'You'),
        ('Database setup', 'Jomar'),
      ]) {
        expect(find.text(task), findsOneWidget);
        expect(find.text(who), findsOneWidget);
      }
      expect(find.text('Use cases'), findsNothing);
      await _scrollTo(tester, find.text('CSC 120 Long quiz'));
      expect(find.text(DeadlinesScreen.laterTitle), findsOneWidget);
      expect(find.text('ITE 13 Midterms'), findsOneWidget);
      expect(find.text(DeadlinesScreen.addLabel), findsOneWidget);
      expect(find.text(DeadlinesScreen.note), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the chips filter by kind', (tester) async {
      await pumpPlanner(tester, open: Routes.deadlines);
      await tester.tap(
        find.byKey(DeadlinesScreen.filterKeyOf(PlannerKind.exam)),
      );
      await tester.pumpAndSettle();
      expect(find.text('DS Midterm'), findsOneWidget);
      expect(find.text('ITE 13 Lab report'), findsNothing);
      expect(find.byType(ProjectCard), findsNothing);
      await tester.tap(
        find.byKey(DeadlinesScreen.filterKeyOf(PlannerKind.project)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProjectCard), findsOneWidget);
      expect(find.text(DeadlinesScreen.thisWeekTitle), findsNothing);
      await tester.tap(
        find.byKey(DeadlinesScreen.filterKeyOf(PlannerKind.task)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DeadlineRow), findsNWidgets(2));
      expect(find.text('DS Midterm'), findsNothing);
    });

    testWidgets('ticking a task saves it', (tester) async {
      final repo = ScriptedPlan();
      await pumpPlanner(tester, open: Routes.deadlines, repo: repo);
      expect(_ticked(tester, labReport), isFalse);
      await tester.tap(labReport);
      await tester.pumpAndSettle();
      expect(_ticked(tester, labReport), isTrue);
      final items = await repo.fetchPlannerItems();
      final saved = items.whereType<PlannedTask>().firstWhere(
        (t) => t.id == 'task-ite13-lab-report',
      );
      expect(saved.done, isTrue);
    });

    testWidgets('ticking a project task moves the progress', (tester) async {
      await pumpPlanner(tester, open: Routes.deadlines);
      await tester.tap(find.text('Login screen'));
      await tester.pumpAndSettle();
      expect(find.text('Milestone 2 · 4 of 5 tasks'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
    });

    testWidgets('the project shows all its tasks on request', (tester) async {
      await pumpPlanner(tester, open: Routes.deadlines);
      await tester.tap(find.text(ProjectCard.showAllLabelOf(5)));
      await tester.pumpAndSettle();
      expect(find.text('Use cases'), findsOneWidget);
      expect(find.text('Wireframes'), findsOneWidget);
      await _scrollTo(tester, find.text(ProjectCard.showFewerLabel));
      await tester.tap(find.text(ProjectCard.showFewerLabel));
      await tester.pumpAndSettle();
      expect(find.text('Use cases'), findsNothing);
    });

    testWidgets('a failed tick unticks under an alert', (tester) async {
      await pumpPlanner(
        tester,
        open: Routes.deadlines,
        repo: ScriptedPlan(failTicks: true),
      );
      await tester.tap(labReport);
      await tester.pumpAndSettle();
      expect(_ticked(tester, labReport), isFalse);
      expect(find.byType(AppAlert), findsOneWidget);
      expect(find.text(DeadlinesScreen.failedTitle), findsOneWidget);
    });

    testWidgets('an exam opens its plan; Add deadline opens AP7', (
      tester,
    ) async {
      final router = await pumpPlanner(tester, open: Routes.deadlines);
      await tester.tap(find.text('DS Midterm'));
      await tester.pumpAndSettle();
      expect(stubOf('plan exam-ds-midterm'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(DeadlinesScreen.addLabel));
      await tester.pumpAndSettle();
      expect(find.text(AddExamScreen.title), findsOneWidget);
    });

    testWidgets('nothing planned: empty, and per filter', (tester) async {
      await pumpPlanner(tester, open: Routes.deadlines, config: _empty);
      expect(find.text(DeadlinesScreen.emptyTitle), findsOneWidget);
      await tester.tap(
        find.byKey(DeadlinesScreen.filterKeyOf(PlannerKind.exam)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No exams ahead'), findsOneWidget);
    });

    testWidgets('an error retries', (tester) async {
      await pumpPlanner(
        tester,
        open: Routes.deadlines,
        repo: ScriptedPlan(failures: 1),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('DS Midterm'), findsOneWidget);
    });

    testWidgets('fits at 360 and with large text', (tester) async {
      await pumpPlanner(
        tester,
        open: Routes.deadlines,
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      await pumpPlanner(
        tester,
        open: Routes.deadlines,
        size: const Size(360, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    test('overdue tasks first; passed exams and done tasks left out', () {
      final now = plannerNow;
      final items = <PlannerItem>[
        PlannedTask(
          id: 'late',
          title: 'Late essay',
          dueAt: now.subtract(const Duration(days: 1)),
        ),
        PlannedTask(
          id: 'done',
          title: 'Done essay',
          dueAt: now.subtract(const Duration(days: 1)),
          done: true,
        ),
        PlannedExam(
          id: 'passed',
          title: 'Old quiz',
          dueAt: now.subtract(const Duration(hours: 1)),
          subjectId: 's',
          type: ExamType.quiz,
        ),
        PlannedTask(
          id: 'later',
          title: 'Far essay',
          dueAt: now.add(const Duration(days: 7)),
        ),
      ];
      final groups = DeadlinesScreen.groupsOf(items, now);
      expect(groups.overdue.map((t) => t.id), ['late']);
      expect(groups.thisWeek, isEmpty);
      expect(groups.later.map((t) => t.id), ['later']);
      expect(DeadlinesScreen.projectsTitleOf(2), 'Group projects');
    });
  });
}
