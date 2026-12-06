import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/streak.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/screens/study_streak_screen.dart';
import 'package:classmeet/features/home/presentation/widgets/streak_freeze_card.dart';
import 'package:classmeet/features/home/presentation/widgets/streak_hero_card.dart';
import 'package:classmeet/features/home/presentation/widgets/streak_week_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'home_test_helpers.dart';

/// Fails its first streak load, then serves the sample.
class _FlakyStreak extends FakeWalletRepository {
  _FlakyStreak() : super(FakeConfig.instant, clock: () => evening);

  int calls = 0;

  @override
  Future<Streak> fetchStreak() async {
    if (++calls == 1) throw Exception('offline');
    return super.fetchStreak();
  }
}

DateTime _day(int day) => DateTime(2026, 11, day);

/// The cards on their own, on a plain page.
Future<void> _pumpCards(
  WidgetTester tester,
  Streak streak,
  DateTime today, {
  Size size = const Size(428, 926),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              StreakHeroCard(days: streak.days),
              StreakWeekCard(streak: streak, today: today),
              StreakFreezeCard(freezesLeft: streak.freezesLeft),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('the week (SS1)', () {
    test('runs Monday to Sunday, across months too', () {
      expect(StreakWeekCard.weekOf(DateTime(2026, 11, 28, 19)), [
        for (var d = 23; d <= 29; d++) _day(d),
      ]);
      expect(StreakWeekCard.weekOf(DateTime(2026, 12, 1, 9)).first, _day(30));
      expect(StreakWeekCard.weekOf(_day(30)).last, DateTime(2026, 12, 6));
    });

    test('each day says studied, today, missed or upcoming', () {
      final streak = Streak(days: 1, studiedDays: [_day(23), _day(25)]);
      final today = DateTime(2026, 11, 26, 9); // Thursday, not studied yet
      expect(
        [
          for (final day in StreakWeekCard.weekOf(today))
            StreakWeekCard.stateOf(streak, day, today),
        ],
        [
          StreakDayState.studied,
          StreakDayState.missed,
          StreakDayState.studied,
          StreakDayState.today,
          StreakDayState.upcoming,
          StreakDayState.upcoming,
          StreakDayState.upcoming,
        ],
      );
      final studiedToday = streak.copyWith(studiedDays: [_day(26)]);
      expect(
        StreakWeekCard.stateOf(studiedToday, _day(26), today),
        StreakDayState.todayStudied,
      );
      expect(StreakWeekCard.summaryOf(streak, today), '2 of 7 days studied');
      expect(StreakWeekCard.todayLabelOf(today), 'Today: Thu');
    });

    test('words the freezes', () {
      expect(StreakFreezeCard.titleOf(1), '1 streak freeze left');
      expect(StreakFreezeCard.titleOf(2), '2 streak freezes left');
      expect(StreakFreezeCard.titleOf(0), 'No streak freezes left');
    });
  });

  group('StudyStreakScreen', () {
    testWidgets('opens from Home with the streak, the week and the freezes', (
      tester,
    ) async {
      // Home's clock: Tuesday 24 November, studied since Thursday the 19th.
      await pumpHome(tester, location: Routes.streak);
      expect(find.byType(StudyStreakScreen), findsOneWidget);
      for (final text in [
        'Study Streak',
        'CURRENT STREAK',
        '6 days',
        'A little practice each day adds up.',
        'This week',
        '2 of 7 days studied',
        'Studied',
        'Today: Tue',
        '1 streak freeze left',
        StreakFreezeCard.body,
        'Continue studying',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final label in [
        'Mon, studied',
        'Tue, today, studied',
        'Wed, upcoming',
        'Sun, upcoming',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      expect(find.byIcon(AppIcons.snowflake), findsOneWidget);
    });

    testWidgets('Continue studying opens the Study tab (92)', (tester) async {
      await pumpHome(tester, location: Routes.streak);
      await _tap(tester, StudyStreakScreen.continueLabel);
      expect(location(tester), Routes.study);
      expect(find.byType(StudyStreakScreen), findsNothing);
    });

    testWidgets('back returns Home, also from a link', (tester) async {
      await pumpHome(tester, location: Routes.streak);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);

      router(tester).go(Routes.streak);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a failed load retries', (tester) async {
      final wallet = _FlakyStreak();
      await pumpHome(
        tester,
        location: Routes.streak,
        overrides: [walletRepositoryProvider.overrideWithValue(wallet)],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(StreakWeekCard), findsNothing);

      await _tap(tester, 'Try again');
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('6 days'), findsOneWidget);
    });

    testWidgets('the error scenario still backs out', (tester) async {
      await pumpHome(tester, config: errorConfig, location: Routes.streak);
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('fits ${size.width.round()} wide with large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: Routes.streak);
        expect(find.byType(StreakWeekCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the cards', () {
    testWidgets('a missed day, today to study, no streak and no freezes', (
      tester,
    ) async {
      final streak = Streak(days: 0, studiedDays: [_day(23), _day(25)]);
      await _pumpCards(tester, streak, DateTime(2026, 11, 26, 9));
      expect(find.text('0 days'), findsOneWidget);
      expect(find.text(StreakHeroCard.startLine), findsOneWidget);
      expect(find.text('No streak freezes left'), findsOneWidget);
      expect(find.bySemanticsLabel('Tue, not studied'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Thu, today, not studied yet'),
        findsOneWidget,
      );
      // Studied days carry a check; the others a dash.
      expect(find.byIcon(AppIcons.check), findsNWidgets(3)); // 2 + legend
      expect(find.text('–'), findsNWidgets(5));
    });

    testWidgets('colours: studied Sage-100, today Sage-500, upcoming ringed', (
      tester,
    ) async {
      final today = DateTime(2026, 11, 28, 19, 30); // Saturday, as drawn
      await _pumpCards(
        tester,
        Streak(
          days: 6,
          freezesLeft: 1,
          studiedDays: [for (var d = 23; d <= 28; d++) _day(d)],
        ),
        today,
      );
      BoxDecoration circleOf(String label) {
        final box = tester.widget<Container>(
          find.descendant(
            of: find.bySemanticsLabel(label),
            matching: find.byType(Container),
          ),
        );
        return box.decoration! as BoxDecoration;
      }

      expect(circleOf('Mon, studied').color, AppColors.sage100);
      expect(circleOf('Sat, today, studied').color, AppColors.sage500);
      final sunday = circleOf('Sun, upcoming');
      expect(sunday.color, AppColors.white);
      expect((sunday.border! as Border).top.color, AppColors.grey300);
      expect(find.text('6 of 7 days studied'), findsOneWidget);
      expect(find.text('Today: Sat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
