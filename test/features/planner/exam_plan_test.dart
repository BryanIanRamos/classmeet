import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/planner.dart';
import 'package:classmeet/features/planner/presentation/screens/exam_plan_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/study_planner_screen.dart';
import 'package:classmeet/features/planner/presentation/widgets/plan_session_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test_helpers.dart';

Color _outline(WidgetTester tester, int index) {
  final row = find.byType(PlanSessionRow).at(index);
  final box = tester.widget<Container>(
    find.descendant(of: row, matching: find.byType(Container)).first,
  );
  return (box.decoration! as BoxDecoration).border!.top.color;
}

void main() {
  final dsPlan = Routes.examPlan(dsMidtermId);

  testWidgets('AP8: countdown, readiness, daily plan and reminders', (
    tester,
  ) async {
    await pumpPlanner(tester, open: dsPlan, realPlan: true);
    expect(find.text(ExamPlanScreen.title), findsOneWidget);
    expect(find.text('5 days'), findsOneWidget);
    expect(
      find.text('until your Data Structures midterm · Tue, Dec 1, 8:00 AM'),
      findsOneWidget,
    );
    expect(find.text(ExamPlanScreen.readinessTitle), findsOneWidget);
    expect(find.text('62%'), findsOneWidget);
    expect(
      find.text(
        'Goal: 80% by Mon, Nov 30. Based on your quiz results in the 5 '
        'topics.',
      ),
      findsOneWidget,
    );
    expect(find.text(ExamPlanScreen.dailyPlanTitle), findsOneWidget);
    expect(find.byType(PlanSessionRow), findsNWidgets(4));
    for (final text in [
      'Fri',
      '27',
      'Trees · weakest topic',
      '12 cards + 5 questions',
      'Graphs',
      'Read recap + 8 questions',
      'Hashing + mistake bank',
      'Fix 9 past mistakes',
      '15 min',
      'Mock exam · all topics',
      '40 items, timed',
      '40 min',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('20 min'), findsNWidgets(2));
    // The next session is outlined darker.
    expect(_outline(tester, 0), AppColors.grey500);
    expect(_outline(tester, 1), AppColors.grey300);

    await tester.scrollUntilVisible(
      find.text('Tue, Dec 1, 6:30 AM · morning of'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(ExamPlanScreen.remindersTitle), findsOneWidget);
    expect(find.text('Every day at 7:00 PM · daily nudge'), findsOneWidget);
    expect(find.text('Sat, Nov 28 · 3 days before'), findsOneWidget);
    expect(find.text('Mon, Nov 30 · 1 day before'), findsOneWidget);
    expect(find.text(ExamPlanScreen.startLabel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("Start today's session opens Study", (tester) async {
    await pumpPlanner(tester, open: dsPlan, realPlan: true);
    await tester.tap(find.text(ExamPlanScreen.startLabel));
    await tester.pumpAndSettle();
    expect(stubOf('study'), findsOneWidget);
  });

  testWidgets('Back pops, or opens the planner from a deep link', (
    tester,
  ) async {
    await pumpPlanner(tester, open: dsPlan, realPlan: true);
    await tester.tap(find.byIcon(AppIcons.chevronLeft));
    await tester.pumpAndSettle();
    expect(stubOf('home'), findsOneWidget);

    await pumpPlanner(tester, open: dsPlan, realPlan: true, deepLink: true);
    await tester.tap(find.byIcon(AppIcons.chevronLeft));
    await tester.pumpAndSettle();
    expect(find.text(StudyPlannerScreen.title), findsOneWidget);
  });

  testWidgets('an unknown exam shows the error state', (tester) async {
    await pumpPlanner(tester, open: Routes.examPlan('nope'), realPlan: true);
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('an exam tomorrow: 1 day, no sessions, reminders ahead only', (
    tester,
  ) async {
    final repo = ScriptedPlan();
    final exam = await repo.addExam(
      ExamDraft(
        type: ExamType.quiz,
        subjectId: geMathSubject,
        startsAt: DateTime(2026, 11, 27, 13),
        topics: const ['Sets'],
        reminders: const [ExamReminder.weekBefore, ExamReminder.morningOf],
      ),
    );
    await pumpPlanner(
      tester,
      open: Routes.examPlan(exam.id),
      realPlan: true,
      repo: repo,
    );
    expect(find.text('1 day'), findsOneWidget);
    expect(
      find.text('until your GE Math quiz · Fri, Nov 27, 1:00 PM'),
      findsOneWidget,
    );
    expect(find.text(ExamPlanScreen.noSessionsNote), findsOneWidget);
    expect(find.text('Fri, Nov 27, 6:30 AM · morning of'), findsOneWidget);
    expect(find.textContaining('1 week before'), findsNothing);
    expect(find.textContaining('daily nudge'), findsNothing);
  });

  testWidgets('fits at 360 and with large text', (tester) async {
    await pumpPlanner(
      tester,
      open: dsPlan,
      realPlan: true,
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
    await pumpPlanner(
      tester,
      open: dsPlan,
      realPlan: true,
      size: const Size(360, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
  });

  group('copy', () {
    final exam = PlannedExam(
      id: 'e',
      title: 'DS Midterm',
      subjectId: dataStructuresSubject,
      type: ExamType.midterm,
      dueAt: DateTime(2026, 11, 26, 13),
      topics: const ['Trees'],
    );

    test('exam day and after', () {
      final now = DateTime(2026, 11, 26, 9, 41);
      expect(ExamPlanScreen.countdownOf(exam, now), 'Today');
      expect(
        ExamPlanScreen.captionOf(exam, 'Data Structures', now),
        'your Data Structures midterm · 1:00 PM',
      );
      final later = DateTime(2026, 11, 28);
      expect(ExamPlanScreen.countdownOf(exam, later), 'Done');
      expect(
        ExamPlanScreen.captionOf(exam, 'Data Structures', later),
        'your Data Structures midterm · Thu, Nov 26',
      );
      expect(ExamPlanScreen.goalLineOf(exam), contains('the 1 topic.'));
    });

    test('no nudge and no reminders: no lines', () {
      expect(
        ExamPlanScreen.reminderLinesOf(exam, DateTime(2026, 11, 20)),
        isEmpty,
      );
    });
  });
}
