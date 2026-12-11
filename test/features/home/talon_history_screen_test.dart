import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/screens/talon_credits_screen.dart';
import 'package:classmeet/features/home/presentation/screens/talon_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'home_test_helpers.dart';

/// Fails its first history load, then serves the sample history.
class _FlakyHistory extends FakeWalletRepository {
  _FlakyHistory() : super(FakeConfig.instant);

  int calls = 0;

  @override
  Future<List<TalonEntry>> fetchTalonHistory() async {
    if (++calls == 1) throw Exception('offline');
    return super.fetchTalonHistory();
  }
}

List<(String, String?)> _rows(WidgetTester tester) => tester
    .widgetList<AppInfoRow>(find.byType(AppInfoRow))
    .map((r) => (r.title, r.caption))
    .toList();

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('TalonHistoryScreen (AH4)', () {
    test('words the day and the change', () {
      final now = DateTime(2026, 11, 24, 19, 30);
      String when(DateTime at) => TalonHistoryScreen.whenOf(at, now);
      expect(when(DateTime(2026, 11, 24)), 'Today');
      expect(when(DateTime(2026, 11, 25, 1)), 'Today'); // ahead of the clock
      expect(when(DateTime(2026, 11, 23, 23, 59)), 'Yesterday');
      expect(when(DateTime(2026, 11, 22)), 'This week');
      expect(when(DateTime(2026, 11, 18)), 'This week');
      expect(when(DateTime(2026, 11, 17, 23)), 'Earlier');
      // Across the end of daylight saving (some zones): still whole days.
      expect(
        TalonHistoryScreen.whenOf(
          DateTime(2026, 10, 31, 12),
          DateTime(2026, 11, 2, 9),
        ),
        'This week',
      );

      expect(
        TalonHistoryScreen.titleOf(
          TalonEntry(amount: 5, source: 'x', at: DateTime(2026, 11, 24)),
          now,
        ),
        'Today · Added +5',
      );
      expect(
        TalonHistoryScreen.titleOf(
          TalonEntry(amount: -2, source: 'x', at: DateTime(2026, 11, 23)),
          now,
        ),
        'Yesterday · Used −2',
      );
    });

    testWidgets('View Talon history opens it; Back returns to 14', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.talonCredits);
      await _tap(tester, 'View Talon history');
      expect(location(tester), Routes.rewardsHistory);
      expect(find.byType(TalonHistoryScreen), findsOneWidget);
      expect(find.text('Talon history'), findsNWidgets(2)); // bar and card

      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(
        (card.eyebrow, card.title, card.body, card.icon, card.tone),
        (
          'TALON ACTIVITY',
          'Talon history',
          'See what added or used your Talons.',
          AppIcons.trophy,
          AppStatusTone.talon,
        ),
      );
      expect(_rows(tester), [
        ('Today · Added +50', 'Talon pack · 50 Talons'),
        ('Today · Used −2', 'AI quiz · Week 2: Number Systems'),
        ('Yesterday · Used −1', 'AI explanation · Binary numbers'),
        ('This week · Added +20', 'Talon pack · 20 Talons'),
      ]);
      // The rows are records, not links.
      for (final row in tester.widgetList<AppInfoRow>(
        find.byType(AppInfoRow),
      )) {
        expect(row.onTap, isNull);
      }

      await _tap(tester, TalonHistoryScreen.backLabel);
      expect(location(tester), Routes.talonCredits);
      expect(find.byType(TalonHistoryScreen), findsNothing);
      expect(find.byType(TalonCreditsScreen), findsOneWidget);

      // The bar's back does the same.
      await _tap(tester, 'View Talon history');
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.talonCredits);
    });

    testWidgets('talons used since show on top when it opens again', (
      tester,
    ) async {
      await pumpHome(tester, location: Routes.rewardsHistory);
      expect(_rows(tester), hasLength(4));
      await _tap(tester, TalonHistoryScreen.backLabel);

      final wallet = container(tester).read(walletRepositoryProvider);
      await tester.runAsync(
        () => wallet.spendTalons(1, reason: 'AI Explain this'),
      );
      unawaited(router(tester).push(Routes.rewardsHistory));
      await tester.pumpAndSettle();
      expect(_rows(tester), hasLength(5));
      expect(_rows(tester).first, ('Today · Used −1', 'AI Explain this'));
    });

    testWidgets('a deep link with nothing under it backs to Talon credits', (
      tester,
    ) async {
      await pumpHome(tester);
      router(tester).go(Routes.rewardsHistory);
      await tester.pumpAndSettle();
      expect(find.byType(TalonHistoryScreen), findsOneWidget);
      await _tap(tester, TalonHistoryScreen.backLabel);
      expect(location(tester), Routes.talonCredits);
    });

    testWidgets('empty: the provisional empty state and the way back', (
      tester,
    ) async {
      await pumpHome(
        tester,
        config: emptyConfig,
        location: Routes.rewardsHistory,
      );
      expect(find.byType(AppInfoRow), findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(TalonHistoryScreen.emptyTitle), findsOneWidget);
      expect(find.text(TalonHistoryScreen.emptyMessage), findsOneWidget);
      expect(find.byType(AppStatusCard), findsOneWidget);
      await _tap(tester, TalonHistoryScreen.backLabel);
      // Pushed over Home here, so it pops back there.
      expect(location(tester), Routes.home);
    });

    testWidgets('error: a retry that loads the history', (tester) async {
      final wallet = _FlakyHistory();
      await pumpHome(
        tester,
        location: Routes.rewardsHistory,
        overrides: [walletRepositoryProvider.overrideWithValue(wallet)],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(AppInfoRow), findsNothing);
      expect(find.byType(AppLoader), findsNothing);

      await _tap(tester, 'Try again');
      expect(find.byType(ErrorState), findsNothing);
      expect(_rows(tester), hasLength(4));
      expect(wallet.calls, 2);
    });

    testWidgets('the error scenario still backs out', (tester) async {
      await pumpHome(
        tester,
        config: errorConfig,
        location: Routes.rewardsHistory,
      );
      expect(find.byType(ErrorState), findsOneWidget);
      await _tap(tester, TalonHistoryScreen.backLabel);
      // Pushed over Home here, so it pops back there.
      expect(location(tester), Routes.home);
    });

    testWidgets('fits 360 wide with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpHome(
        tester,
        size: const Size(360, 640),
        location: Routes.rewardsHistory,
      );
      expect(_rows(tester), hasLength(4));
      expect(tester.takeException(), isNull);
    });
  });
}
