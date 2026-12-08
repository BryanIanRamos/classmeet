import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/planner.dart';
import 'package:classmeet/features/planner/application/planner_providers.dart';
import 'package:classmeet/features/planner/presentation/screens/add_exam_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/study_planner_screen.dart';
import 'package:classmeet/features/planner/presentation/widgets/planner_focus_card.dart';
import 'package:classmeet/features/planner/presentation/widgets/planner_week_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'planner_test_helpers.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);

DateTime _nov(int day) => DateTime(2026, 11, day);

Color? _cellColor(WidgetTester tester, DateTime day) =>
    tester.widget<Material>(find.byKey(PlannerWeekStrip.keyOf(day))).color;

Color? _dotColor(WidgetTester tester, DateTime day) {
  final dot = find.byKey(PlannerWeekStrip.dotKeyOf(day));
  if (dot.evaluate().isEmpty) return null;
  final box = tester.widget<Container>(dot).decoration! as BoxDecoration;
  return box.color;
}

void main() {
  testWidgets('AP6: the week, the DS midterm card, today and upcoming', (
    tester,
  ) async {
    await pumpPlanner(tester);
    expect(find.text(StudyPlannerScreen.title), findsOneWidget);

    // Monday 23 to Sunday 29, today (Thursday) selected.
    for (final day in [23, 24, 25, 26, 27, 28, 29]) {
      expect(find.byKey(PlannerWeekStrip.keyOf(_nov(day))), findsOneWidget);
    }
    expect(find.text('Thu'), findsOneWidget);
    expect(_cellColor(tester, _nov(26)), AppColors.sage500);
    expect(_cellColor(tester, _nov(25)), AppColors.grey50);
    expect(_dotColor(tester, _nov(23)), AppColors.sage500);
    expect(_dotColor(tester, _nov(26)), AppColors.white);
    expect(_dotColor(tester, _nov(27)), AppColors.sage100);
    expect(_dotColor(tester, _nov(29)), AppColors.sage100);

    expect(find.text('DS Midterm'), findsOneWidget);
    expect(find.text('in 5 days'), findsOneWidget);
    expect(find.text('62% ready · 3 topics left to review'), findsOneWidget);

    expect(find.text('Today · 18 min'), findsOneWidget);
    expect(find.text('Review 12 due cards'), findsOneWidget);
    expect(find.text('Spaced repetition · 8 min'), findsOneWidget);
    expect(find.text('Week 3: Hardware'), findsOneWidget);
    expect(find.text('Read and quick quiz · 6 min'), findsOneWidget);
    expect(find.text('Boss rematch: The Hydra'), findsOneWidget);
    expect(find.text('5 due enumeration items · 4 min'), findsOneWidget);
    // The two done this morning are not listed.
    expect(find.text('Warm-up: 10 cards'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('CSC 120 Long quiz'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(StudyPlannerScreen.upcomingTitle), findsOneWidget);
    expect(find.text('ITE 13 Midterms'), findsOneWidget);
    expect(find.text('Saturday, December 5'), findsOneWidget);
    expect(find.text('Sunday, December 6'), findsOneWidget);
    expect(find.text(StudyPlannerScreen.addLabel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a later day lists its sessions; a past day what was done', (
    tester,
  ) async {
    final router = await pumpPlanner(tester);
    await tester.tap(find.byKey(PlannerWeekStrip.keyOf(_nov(27))));
    await tester.pumpAndSettle();
    expect(_cellColor(tester, _nov(27)), AppColors.sage500);
    expect(_cellColor(tester, _nov(26)), AppColors.grey50);
    // Today's dot turns Sage-500 once it is not selected.
    expect(_dotColor(tester, _nov(26)), AppColors.sage500);
    expect(find.text('Fri, Nov 27 · 20 min'), findsOneWidget);
    expect(find.text('Trees · weakest topic'), findsOneWidget);
    expect(find.text('12 cards + 5 questions · 20 min'), findsOneWidget);
    await tester.tap(find.text('Trees · weakest topic'));
    await tester.pumpAndSettle();
    expect(stubOf('plan $dsMidtermId'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(PlannerWeekStrip.keyOf(_nov(25))));
    await tester.pumpAndSettle();
    expect(find.text('Wed, Nov 25'), findsOneWidget);
    expect(find.text('Done · Read and quick quiz · 6 min'), findsOneWidget);
    expect(find.text('Done · Mistake bank · 4 min'), findsOneWidget);
  });

  testWidgets('rows open their tools; the card and upcoming the plans', (
    tester,
  ) async {
    final router = await pumpPlanner(tester);
    Future<void> openAndBack(Finder row, String expected) async {
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(stubOf(expected), findsOneWidget);
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(Routes.studyPlan);
      }
      await tester.pumpAndSettle();
    }

    await openAndBack(
      find.text('Review 12 due cards'),
      'flashcards networking-flashcards',
    );
    await openAndBack(find.text('Week 3: Hardware'), 'reader week-3');
    await openAndBack(find.text('DS Midterm'), 'plan $dsMidtermId');
    await openAndBack(find.text('Boss rematch: The Hydra'), 'play');
    await tester.scrollUntilVisible(
      find.text('ITE 13 Midterms'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await openAndBack(find.text('ITE 13 Midterms'), 'plan $ite13MidtermsId');
    await tester.tap(find.text(StudyPlannerScreen.addLabel));
    await tester.pumpAndSettle();
    expect(find.text(AddExamScreen.heading), findsOneWidget);
  });

  testWidgets('Back pops, or goes Home from a deep link', (tester) async {
    await pumpPlanner(tester);
    await tester.tap(find.byIcon(AppIcons.chevronLeft));
    await tester.pumpAndSettle();
    expect(stubOf('home'), findsOneWidget);

    final deep = await pumpPlanner(tester, deepLink: true);
    await tester.tap(find.byIcon(AppIcons.chevronLeft));
    await tester.pumpAndSettle();
    expect(stubOf('home'), findsOneWidget);
    expect(deep.canPop(), isFalse);
  });

  testWidgets('today with everything done says so', (tester) async {
    await pumpPlanner(tester, repo: ScriptedPlan(allDoneToday: true));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text(StudyPlannerScreen.allDoneNote), findsOneWidget);
  });

  testWidgets('a new student sees the empty state and can add', (tester) async {
    await pumpPlanner(tester, config: _empty);
    expect(find.text(StudyPlannerScreen.emptyTitle), findsOneWidget);
    expect(find.text(StudyPlannerScreen.emptyMessage), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byType(PlannerFocusCard), findsNothing);
    final add = tester.widget<AppButton>(
      find.widgetWithText(AppButton, StudyPlannerScreen.addLabel),
    );
    expect(add.onPressed, isNotNull);
  });

  testWidgets('an error retries', (tester) async {
    final repo = ScriptedPlan(failures: 1);
    await pumpPlanner(tester, repo: repo);
    expect(find.byType(ErrorState), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('DS Midterm'), findsOneWidget);
  });

  testWidgets('fits at 360 and with large text', (tester) async {
    await pumpPlanner(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await pumpPlanner(tester, size: const Size(360, 640), textScale: 1.3);
    expect(tester.takeException(), isNull);
    expect(find.text('Thu'), findsOneWidget);
  });

  group('logic', () {
    final now = DateTime(2026, 11, 26, 9, 41);
    PlannedExam exam(String id, ExamType type, int days) => PlannedExam(
      id: id,
      title: id,
      subjectId: 's',
      type: type,
      dueAt: DateTime(2026, 11, 26 + days, 8),
    );

    test('the focus is the soonest major exam ahead', () {
      final items = [
        exam('past', ExamType.midterm, -1),
        exam('quiz', ExamType.quiz, 1),
        exam('mid', ExamType.midterm, 5),
        exam('fin', ExamType.finals, 9),
      ];
      expect(focusExamOf(items, now)!.id, 'mid');
      expect(
        upcomingExamsOf(items, focusExamOf(items, now), now).map((e) => e.id),
        ['quiz', 'fin'],
      );
      expect(focusExamOf([exam('quiz', ExamType.quiz, 1)], now)!.id, 'quiz');
      expect(focusExamOf(const [], now), isNull);
    });

    test('mondays and readiness lines', () {
      expect(mondayOf(DateTime(2026, 11, 29, 23)), _nov(23));
      expect(mondayOf(_nov(23)), _nov(23));
      final ready = exam(
        'a',
        ExamType.midterm,
        3,
      ).copyWith(readiness: 0.9, topicsToReview: const []);
      expect(PlannerFocusCard.readinessLineOf(ready), '90% ready · on track');
      final one = ready.copyWith(readiness: 0.5, topicsToReview: ['Trees']);
      expect(
        PlannerFocusCard.readinessLineOf(one),
        '50% ready · 1 topic left to review',
      );
    });
  });
}
