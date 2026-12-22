import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/features/play/application/results_controller.dart';
import 'package:classmeet/features/play/presentation/screens/leaderboard_screen.dart';
import 'package:classmeet/features/play/presentation/widgets/ranking_privacy_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import 'mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// The full leaderboard behind "View all" (GAP-19).

Future<void> _open(
  WidgetTester tester, {
  String? scope,
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
}) async {
  useSize(tester, size);
  await pumpHome(
    tester,
    config: config,
    size: size,
    location: Routes.leaderboard(sampleQuizId, scope: scope),
  );
}

bool _chosen(WidgetTester tester, LeaderboardScope scope) => tester
    .widget<AppChip>(find.byKey(ResultsLeaderboard.scopeKey(scope)))
    .selected;

final _rows = find.byType(ResultsLeaderboardRow);

void main() {
  test('scopeOf reads the query, else the first chip', () {
    expect(LeaderboardScreen.scopeOf('link'), LeaderboardScope.link);
    expect(LeaderboardScreen.scopeOf(null), LeaderboardScope.friend);
    expect(LeaderboardScreen.scopeOf('nope'), LeaderboardScope.friend);
  });

  testWidgets('every row, on the chip in the route', (tester) async {
    await _open(tester, scope: 'classScope');
    expect(find.text(LeaderboardScreen.title), findsOneWidget);
    expect(find.text(ResultsLeaderboard.viewAllLabel), findsNothing);
    expect(_chosen(tester, LeaderboardScope.classScope), isTrue);
    final all = [...sampleLeaderboard, ...sampleLeaderboardRest];
    for (final entry in all) {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('results-row-${entry.rank}')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    expect(
      all.length,
      greaterThan(ResultsLeaderboardController.previewRows + 1),
    );
  });

  testWidgets('another chip loads its rows', (tester) async {
    await _open(tester);
    expect(_chosen(tester, LeaderboardScope.friend), isTrue);
    await tester.tap(
      find.byKey(ResultsLeaderboard.scopeKey(LeaderboardScope.link)),
    );
    await tester.pumpAndSettle();
    expect(_chosen(tester, LeaderboardScope.link), isTrue);
    expect(_rows, findsWidgets);
  });

  testWidgets('your row opens the ranking privacy sheet', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('results-row-4')));
    await tester.pumpAndSettle();
    expect(find.byType(RankingPrivacySheet), findsOneWidget);
  });

  testWidgets('nobody ranked yet', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.empty,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('a failed load shows the error with its chips', (tester) async {
    await _open(
      tester,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    expect(find.byType(ErrorState), findsOneWidget);
    expect(_chosen(tester, LeaderboardScope.friend), isTrue);
  });

  testWidgets('fits 360 with text ×1.3', (tester) async {
    setTextScale(tester, 1.3);
    await _open(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
  });
}
