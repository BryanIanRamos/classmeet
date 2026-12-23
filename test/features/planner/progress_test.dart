import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/learning_progress.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/planner/application/planner_providers.dart';
import 'package:classmeet/features/planner/presentation/screens/deadlines_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/learning_progress_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/study_planner_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/topic_mastery_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/weekly_recap_screen.dart';
import 'package:classmeet/features/planner/presentation/widgets/mastery_trend_chart.dart';
import 'package:classmeet/features/planner/presentation/widgets/topic_mastery_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);

class _FlakyProgress extends ScriptedPlan {
  var _failed = false;

  @override
  Future<LearningProgress> fetchProgress(ProgressRange range) {
    if (!_failed) {
      _failed = true;
      return Future.error(const RepositoryException('progress down'));
    }
    return super.fetchProgress(range);
  }
}

void main() {
  group('AP9 Learning progress', () {
    testWidgets('semester: before vs now, the trend, topics and rows', (
      tester,
    ) async {
      await pumpPlanner(tester, open: Routes.learningProgress);
      expect(find.text(LearningProgressScreen.title), findsOneWidget);
      final semester = tester.widget<AppChip>(
        find.byKey(LearningProgressScreen.rangeKeyOf(ProgressRange.semester)),
      );
      expect(semester.selected, isTrue);
      expect(find.text('Before vs now · Data Structures'), findsOneWidget);
      expect(find.text('Week 1'), findsOneWidget);
      expect(find.text('48%'), findsOneWidget);
      expect(find.text('Now'), findsOneWidget);
      expect(find.text('76%'), findsOneWidget);
      expect(
        find.text(
          '+28 points since you started. You now get linked lists right 4 '
          'out of 5 times.',
        ),
        findsOneWidget,
      );
      expect(find.text(LearningProgressScreen.trendTitle), findsOneWidget);
      expect(find.text('per week'), findsOneWidget);
      for (var w = 1; w <= 7; w++) {
        expect(find.text('W$w'), findsOneWidget);
      }
      // Bars rise with the score; the latest is Sage-500.
      final first = tester.getSize(find.byKey(MasteryTrendChart.barKeyOf(0)));
      final last = tester.getSize(find.byKey(MasteryTrendChart.barKeyOf(6)));
      expect(first.height, closeTo(MasteryTrendChart.height * 0.48, 0.01));
      expect(last.height, closeTo(MasteryTrendChart.height * 0.76, 0.01));
      final lastBox =
          tester
                  .widget<Container>(find.byKey(MasteryTrendChart.barKeyOf(6)))
                  .decoration!
              as BoxDecoration;
      expect(lastBox.color, AppColors.sage500);

      await tester.scrollUntilVisible(
        find.text(LearningProgressScreen.deadlinesTitle),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(TopicMasteryBar), findsNWidgets(3));
      expect(find.text('Arrays'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('45% · needs review'), findsOneWidget);
      expect(find.text('Graphs'), findsNothing);
      expect(find.text('Weekly recap · Nov 20–26'), findsOneWidget);
      expect(find.text(LearningProgressScreen.recapSubtitle), findsOneWidget);
      expect(find.text('3 due this week'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the ranges switch the comparison', (tester) async {
      await pumpPlanner(tester, open: Routes.learningProgress);
      await tester.tap(
        find.byKey(LearningProgressScreen.rangeKeyOf(ProgressRange.month)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Week 4'), findsOneWidget);
      expect(find.textContaining('+13 points this month.'), findsOneWidget);
      expect(find.text('W1'), findsNothing);
      await tester.tap(
        find.byKey(LearningProgressScreen.rangeKeyOf(ProgressRange.week)),
      );
      await tester.pumpAndSettle();
      expect(find.text('per day'), findsOneWidget);
      expect(find.textContaining('+4 points this week.'), findsOneWidget);
    });

    testWidgets('View all, the recap and deadlines open their pages', (
      tester,
    ) async {
      final router = await pumpPlanner(tester, open: Routes.learningProgress);
      await tester.scrollUntilVisible(
        find.text(LearningProgressScreen.deadlinesTitle),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(LearningProgressScreen.viewAllLabel));
      await tester.pumpAndSettle();
      expect(find.text('DS mastery'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly recap · Nov 20–26'));
      await tester.pumpAndSettle();
      expect(find.text(WeeklyRecapScreen.heading), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(LearningProgressScreen.deadlinesTitle));
      await tester.pumpAndSettle();
      expect(find.text(DeadlinesScreen.addLabel), findsOneWidget);
    });

    testWidgets('the planner bar action opens it', (tester) async {
      await pumpPlanner(tester);
      await tester.tap(find.byIcon(AppIcons.chartNoAxesColumnIncreasing));
      await tester.pumpAndSettle();
      expect(find.text(LearningProgressScreen.title), findsOneWidget);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.text(StudyPlannerScreen.title), findsOneWidget);
    });

    testWidgets('a new student: empty state, the rows stay', (tester) async {
      await pumpPlanner(tester, open: Routes.learningProgress, config: _empty);
      expect(find.text(LearningProgressScreen.emptyTitle), findsOneWidget);
      expect(find.byType(MasteryTrendChart), findsNothing);
      expect(find.text('Nothing due this week'), findsOneWidget);
    });

    testWidgets('an error retries', (tester) async {
      await pumpPlanner(
        tester,
        open: Routes.learningProgress,
        repo: _FlakyProgress(),
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('76%'), findsOneWidget);
    });

    testWidgets('fits at 360 and with large text', (tester) async {
      await pumpPlanner(
        tester,
        open: Routes.learningProgress,
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      await pumpPlanner(
        tester,
        open: Routes.learningProgress,
        size: const Size(360, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });

    test('change lines', () {
      const down = LearningProgress(
        range: ProgressRange.week,
        subjectId: 's',
        startScore: 0.6,
        nowScore: 0.59,
      );
      expect(LearningProgressScreen.changeLineOf(down), '−1 point this week.');
      expect(
        LearningProgressScreen.changeLineOf(
          down.copyWith(nowScore: 0.6, range: ProgressRange.semester),
        ),
        'No change since you started.',
      );
      expect(
        LearningProgressScreen.dueLineOf(null),
        'Exams, tasks and group projects',
      );
    });

    test('due this week: from now to the seventh day', () async {
      final repo = ScriptedPlan();
      final items = await repo.fetchPlannerItems();
      expect(dueThisWeekOf(items, plannerNow).map((i) => i.title), [
        'ITE 13 Lab report',
        'GE Math problem set 4',
        'DS Midterm',
      ]);
    });
  });

  group('AP10 Topic mastery', () {
    final ite13 = Routes.topicMastery(ite13Subject);

    testWidgets('ITE 13: topics, best mode and the two buttons', (
      tester,
    ) async {
      await pumpPlanner(tester, open: ite13);
      expect(find.text('ITE 13 mastery'), findsOneWidget);
      expect(find.byType(TopicMasteryBar), findsNWidgets(5));
      for (final (topic, value) in [
        ('Computer basics', '92%'),
        ('Number systems', '55%'),
        ('Hardware', '74%'),
        ('Software', '81%'),
        ('Networks', '30%'),
      ]) {
        expect(find.text(topic), findsOneWidget);
        expect(find.text(value), findsOneWidget);
      }
      // The large bar shows the score alone.
      expect(find.textContaining('needs review'), findsNothing);
      expect(find.text(TopicMasteryScreen.bestModeLabel), findsOneWidget);
      expect(find.text('Visual mind maps: +18% quiz scores'), findsOneWidget);
      expect(find.text('Based on your last 12 quizzes'), findsOneWidget);
      expect(find.text(TopicMasteryScreen.reviewLabel), findsOneWidget);
      expect(find.text(TopicMasteryScreen.bossLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the buttons open the reviewers and Play', (tester) async {
      final router = await pumpPlanner(tester, open: ite13);
      await tester.tap(find.text(TopicMasteryScreen.reviewLabel));
      await tester.pumpAndSettle();
      expect(stubOf('tool reviewer'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(TopicMasteryScreen.bossLabel));
      await tester.pumpAndSettle();
      expect(stubOf('play'), findsOneWidget);
    });

    testWidgets('no best mode: no card; an unknown subject: error', (
      tester,
    ) async {
      await pumpPlanner(tester, open: Routes.topicMastery(csc120Subject));
      expect(find.text('CSC 120 mastery'), findsOneWidget);
      expect(find.text(TopicMasteryScreen.bestModeLabel), findsNothing);
      await pumpPlanner(tester, open: Routes.topicMastery('nope'));
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('fits at 360 and with large text', (tester) async {
      await pumpPlanner(tester, open: ite13, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await pumpPlanner(
        tester,
        open: ite13,
        size: const Size(360, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
