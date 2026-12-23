import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/models/quest.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/application/home_providers.dart';
import 'package:classmeet/features/home/presentation/home_format.dart';
import 'package:classmeet/features/home/presentation/screens/home_dashboard_screen.dart';
import 'package:classmeet/features/home/presentation/screens/notifications_screen.dart';
import 'package:classmeet/features/home/presentation/screens/search_screen.dart';
import 'package:classmeet/features/home/presentation/screens/study_streak_screen.dart';
import 'package:classmeet/features/home/presentation/screens/talon_credits_screen.dart';
import 'package:classmeet/features/home/presentation/widgets/home_quest_card.dart';
import 'package:classmeet/features/home/presentation/widgets/home_stat_card.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'home_test_helpers.dart';

Finder statCard(String title) =>
    find.byWidgetPredicate((w) => w is HomeStatCard && w.title == title);

void main() {
  testWidgets('shows the header, hero card and stat cards from the fakes', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.byType(HomeDashboardScreen), findsOneWidget);

    // Header: username greeting (D-19) and program · school.
    expect(find.text('Good evening, Bryan!'), findsOneWidget);
    expect(find.text('BSIT 2A · CSU'), findsOneWidget);

    // Hero card.
    expect(find.text('YOUR DAILY PROGRESS'), findsOneWidget);
    expect(find.text('You got this!'), findsOneWidget);
    expect(find.text('3 activities remaining'), findsOneWidget);
    expect(find.text('Continue studying'), findsOneWidget);

    // Stat cards: streak 6 / 1 freeze, wallet 24 talons (INC-5).
    final streak = tester.widget<HomeStatCard>(statCard('Study streak'));
    expect((streak.value, streak.unit), ('6', 'days'));
    expect(streak.caption, '1 streak freeze left');
    expect(streak.linkLabel, 'View streak');
    final talons = tester.widget<HomeStatCard>(statCard('Talon credits'));
    expect((talons.value, talons.unit), ('24', 'talons'));
    expect(talons.caption, 'For AI features');
    expect(talons.linkLabel, 'View credits');
    expect(find.text('24'), findsOneWidget);
    expect(find.text('View credits'), findsOneWidget);
  });

  testWidgets('bell opens notifications', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.bySemanticsLabel('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(location(tester), Routes.notifications);
  });

  testWidgets('search icon opens Search (GAP-28)', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(location(tester), Routes.search);
  });

  testWidgets('avatar opens the profile', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.profile);
  });

  testWidgets('Continue studying opens the in-progress reviewer', (
    tester,
  ) async {
    await pumpHome(tester);
    await tester.tap(find.text('Continue studying'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.reader('data-structure-reviewer'));
  });

  testWidgets('streak card opens Study Streak (SS1), talon card the credits', (
    tester,
  ) async {
    await pumpHome(tester);
    await tester.tap(statCard('Study streak'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.streak);
    expect(find.byType(StudyStreakScreen), findsOneWidget);

    router(tester).go(Routes.home);
    await tester.pumpAndSettle();
    await tester.tap(statCard('Talon credits'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.talonCredits);
    expect(find.byType(TalonCreditsScreen), findsOneWidget);
  });

  testWidgets('empty scenario: nothing planned today, Continue opens Study', (
    tester,
  ) async {
    await pumpHome(tester, config: emptyConfig);
    expect(find.text('All done for today'), findsOneWidget);
    expect(find.textContaining('remaining'), findsNothing);
    await tester.tap(find.text('Continue studying'));
    await tester.pumpAndSettle();
    expect(location(tester), Routes.study);
  });

  testWidgets('error scenario: nameless greeting and a retryable error', (
    tester,
  ) async {
    await pumpHome(tester, config: errorConfig);
    expect(find.text('Good evening!'), findsOneWidget);
    expect(find.text('BSIT 2A · CSU'), findsNothing);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text('You got this!'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the lower sections from the fakes', (tester) async {
    await pumpHome(tester, size: const Size(428, 2000));
    expect(find.text('Coming up next'), findsOneWidget);
    expect(find.text('View study plan'), findsOneWidget);
    expect(find.text('IT109 Midterm'), findsOneWidget);
    expect(richLine('3 activities left · In 5 days'), findsOneWidget);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('Pick up where you left off'), findsOneWidget);
    expect(find.text('Data Structure Reviewer'), findsOneWidget);
    expect(richLine('1 module left · 40% read'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('Earn study points'), findsOneWidget);
    expect(find.text('General Knowledge Quiz'), findsOneWidget);
    expect(find.text('Weekly Survey'), findsOneWidget);
    // The sample quiz reward is already claimed (frame 14's data, GAP-27).
    expect(richLine('Reward claimed · Resets at midnight'), findsOneWidget);
    // The survey closes at the end of Sunday 2026-11-29.
    expect(
      richLine('+25 study points · Available until Sunday'),
      findsOneWidget,
    );
  });

  group('quests after a claim (GAP-27)', () {
    Future<void> pumpWith(
      WidgetTester tester,
      List<QuestStatus> statuses,
    ) => pumpHome(
      tester,
      size: const Size(428, 2000),
      overrides: [
        questsProvider.overrideWith((ref) async {
          final quests = await ref.watch(questRepositoryProvider).fetchQuests();
          final home = [
            for (final q in quests)
              if (q.kind != QuestKind.milestone) q,
          ];
          expect(home.map((q) => q.kind), [QuestKind.daily, QuestKind.survey]);
          return [
            for (final (i, q) in home.indexed) q.copyWith(status: statuses[i]),
          ];
        }),
      ],
    );

    testWidgets('unclaimed quests show their reward', (tester) async {
      await pumpWith(tester, [QuestStatus.available, QuestStatus.completed]);
      expect(find.text('Earn study points'), findsOneWidget);
      expect(richLine('+25 study points · Resets at midnight'), findsOneWidget);
      expect(
        richLine('+25 study points · Available until Sunday'),
        findsOneWidget,
      );
      expect(find.textContaining(HomeQuestCard.claimedLabel), findsNothing);
    });

    testWidgets('a claimed quest says so and still opens', (tester) async {
      await pumpWith(tester, [QuestStatus.available, QuestStatus.claimed]);
      expect(richLine('+25 study points · Resets at midnight'), findsOneWidget);
      expect(
        richLine('Reward claimed · Available until Sunday'),
        findsOneWidget,
      );
      await tester.tap(find.text('Weekly Survey'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.weeklySurvey);
    });

    testWidgets('the section hides once every quest is claimed', (
      tester,
    ) async {
      await pumpWith(tester, [QuestStatus.claimed, QuestStatus.claimed]);
      expect(find.text('Pick up where you left off'), findsOneWidget);
      expect(find.text('Earn study points'), findsNothing);
      expect(find.byType(HomeQuestCard), findsNothing);
    });
  });

  for (final (label, finder, expected) in <(String, Finder, String)>[
    ('View study plan link', find.text('View study plan'), Routes.studyPlan),
    ('goal card', find.text('IT109 Midterm'), Routes.studyPlan),
    (
      'material card',
      find.text('Data Structure Reviewer'),
      Routes.reader('data-structure-reviewer'),
    ),
    ('quiz card', find.text('General Knowledge Quiz'), Routes.dailyQuiz),
    ('survey card', find.text('Weekly Survey'), Routes.weeklySurvey),
  ]) {
    testWidgets('$label navigates', (tester) async {
      await pumpHome(tester);
      await reveal(tester, finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(location(tester), expected);
    });
  }

  testWidgets('empty scenario hides the lower sections', (tester) async {
    await pumpHome(tester, config: emptyConfig, size: const Size(428, 2000));
    expect(find.text('Coming up next'), findsNothing);
    expect(find.text('Pick up where you left off'), findsNothing);
    expect(find.text('Earn study points'), findsNothing);
  });

  testWidgets('no overflow at 360 dp', (tester) async {
    await pumpHome(tester, size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    expect(find.text('For AI features'), findsOneWidget);
    await reveal(tester, find.text('Weekly Survey'));
    expect(tester.takeException(), isNull);
  });

  group('home_format', () {
    test('weekday names and the survey availability', () {
      expect(weekdayName(DateTime(2026, 11, 23)), 'Monday');
      expect(weekdayName(DateTime(2026, 11, 29)), 'Sunday');
      expect(
        availableUntilLabel(DateTime(2026, 11, 27, 23, 59)),
        'Available until Friday',
      );
    });

    test('counts calendar days from now', () {
      final now = DateTime(2026, 11, 24, 23, 59);
      expect(daysUntil(now, DateTime(2026, 11, 25, 0, 1)), 1);
      expect(daysUntil(now, DateTime(2026, 11, 29, 8)), 5);
      expect(dueLabel(0), 'Today');
      expect(dueLabel(-2), 'Today');
      expect(dueLabel(1), 'In 1 day');
      expect(dueLabel(5), 'In 5 days');
      expect(activitiesLeftLabel(1), '1 activity left');
      expect(activitiesLeftLabel(3), '3 activities left');
    });
  });

  group('greetingFor', () {
    test('morning before noon, afternoon until 6 PM, then evening', () {
      expect(greetingFor(DateTime(2026, 1, 1, 0, 5)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 11, 59)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 12)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 17, 59)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 18)), 'Good evening');
    });
  });
}
