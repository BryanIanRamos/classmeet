import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/features/play/application/results_controller.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

/// The width of the leaderboard on the 428 frame: the page's 16 at each side.
const _width = 396.0;

final _section = find.byType(ResultsLeaderboard);
final _rows = find.byType(ResultsLeaderboardRow);

Finder _chip(LeaderboardScope scope) =>
    find.byKey(ResultsLeaderboard.scopeKey(scope));

Future<void> _pump(
  WidgetTester tester, {
  LeaderboardScope scope = LeaderboardScope.friend,
  ResultsLeaderboardStatus status = ResultsLeaderboardStatus.ready,
  List<LeaderboardEntry> entries = sampleLeaderboard,
  ValueChanged<LeaderboardScope>? onScopeSelected,
  VoidCallback? onRetry,
  VoidCallback? onViewAll,
  ValueChanged<LeaderboardEntry>? onYouTap,
  double width = _width,
  double textScale = 1,
}) => pumpResultsWidget(
  tester,
  ResultsLeaderboard(
    scope: scope,
    status: status,
    entries: entries,
    onScopeSelected: onScopeSelected ?? (_) {},
    onRetry: onRetry ?? () {},
    onViewAll: onViewAll ?? () {},
    onYouTap: onYouTap,
  ),
  width: width,
  textScale: textScale,
);

/// The scope of the one chip that is chosen.
LeaderboardScope? _chosen(WidgetTester tester) {
  final chosen = [
    for (final scope in LeaderboardScope.values)
      if (tester.widget<AppChip>(_chip(scope)).selected) scope,
  ];
  return chosen.length == 1 ? chosen.single : null;
}

void main() {
  setUpAll(loadAppFonts);

  group('ResultsLeaderboard: the design (spec 132, "Frame 1329")', () {
    testWidgets('has the heading, "View all", three chips and the rows', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Class leaderboard'), findsOneWidget);
      expect(find.text('View all'), findsOneWidget);
      for (final label in ['Friend', 'Class', 'Link']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(_rows, findsNWidgets(4));
      expect(find.text('First attempt counts for ranking'), findsOneWidget);
    });

    testWidgets('lists the rows in order, as the repository gave them', (
      tester,
    ) async {
      await _pump(tester);
      final names = [
        for (final row in tester.widgetList<ResultsLeaderboardRow>(_rows))
          row.entry.name,
      ];
      expect(names, [
        'Joshua Rosales',
        'Big Mac',
        'Anonymous Hoot',
        'Owl_4821',
      ]);
    });

    testWidgets('the heading is B2, "View all" B3 Grey-500', (tester) async {
      await _pump(tester);
      expectToken(
        styleOf(tester, 'Class leaderboard'),
        AppTypography.b2,
        AppColors.grey900,
      );
      expectToken(
        styleOf(tester, 'View all'),
        AppTypography.b3,
        AppColors.grey500,
      );
      expectToken(
        styleOf(tester, 'First attempt counts for ranking'),
        AppTypography.c3,
        AppColors.grey500,
      );
    });

    testWidgets('the footnote is centred under the rows', (tester) async {
      await _pump(tester);
      final note = tester.getRect(
        find.text('First attempt counts for ranking'),
      );
      expect(note.center.dx, closeTo(_width / 2, 0.5));
      expect(note.top, greaterThan(tester.getRect(_rows.last).bottom));
      expect(
        tester
            .widget<Text>(find.text('First attempt counts for ranking'))
            .textAlign,
        TextAlign.center,
      );
    });

    testWidgets('the heading stays "Class leaderboard" under every chip', (
      tester,
    ) async {
      for (final scope in LeaderboardScope.values) {
        await _pump(tester, scope: scope);
        expect(
          find.text('Class leaderboard'),
          findsOneWidget,
          reason: '$scope',
        );
      }
    });
  });

  group('ResultsLeaderboard: geometry', () {
    testWidgets('a 48 tall heading line, with 8 to the chips', (tester) async {
      await _pump(tester);
      const near = 0.5;
      final title = rectIn(tester, _section, find.text('Class leaderboard'));
      final link = rectIn(tester, _section, find.text('View all'));
      final friend = rectIn(tester, _section, _chip(LeaderboardScope.friend));
      expect(title.left, closeTo(0, near));
      expect(link.right, closeTo(_width, near));
      expect(title.center.dy, closeTo(24, near), reason: 'the line is 48 tall');
      expect(link.center.dy, closeTo(24, near));
      expect(friend.top, closeTo(48 + 8, near));
    });

    testWidgets('three chips, 36 high, 16 apart, sharing the width', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final chips = [
        for (final scope in LeaderboardScope.values)
          tester.getRect(_chip(scope)),
      ];
      for (var i = 0; i < chips.length; i++) {
        expect(chips[i].height, closeTo(36, near), reason: 'chip $i');
        expect(chips[i].width, closeTo((_width - 2 * 16) / 3, near));
        if (i > 0) {
          expect(chips[i].left - chips[i - 1].right, closeTo(16, near));
        }
      }
      expect(chips.first.left, closeTo(0, near));
      expect(chips.last.right, closeTo(_width, near));
    });

    testWidgets('the rows are 8 under the chips, 8 in, 8 apart', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final chips = rectIn(tester, _section, _chip(LeaderboardScope.link));
      final rows = [
        for (var i = 0; i < 4; i++) rectIn(tester, _section, _rows.at(i)),
      ];
      // 8 under the chips, then the 8 of padding around the rows.
      expect(rows.first.top, closeTo(chips.bottom + 8 + 8, near));
      for (final row in rows) {
        expect(row.left, closeTo(8, near));
        expect(row.width, closeTo(_width - 16, near));
        expect(row.height, closeTo(56, near));
      }
      for (var i = 1; i < rows.length; i++) {
        expect(rows[i].top - rows[i - 1].bottom, closeTo(8, near));
      }
    });

    testWidgets('"View all" is a 48 tall tap target', (tester) async {
      await _pump(tester);
      final target = tester.getRect(
        find
            .ancestor(
              of: find.text('View all'),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      expect(target.height, closeTo(48, 0.5));
    });
  });

  group('ResultsLeaderboard: the chips', () {
    testWidgets('are outline choice chips, the chosen one filled', (
      tester,
    ) async {
      await _pump(tester, scope: LeaderboardScope.classScope);
      for (final scope in LeaderboardScope.values) {
        final chip = tester.widget<AppChip>(_chip(scope));
        expect(chip.kind, AppChipKind.choice);
        expect(chip.style, AppChipStyle.outline);
        expect(chip.label, scope.label);
        expect(chip.selected, scope == LeaderboardScope.classScope);
      }
      expect(_chosen(tester), LeaderboardScope.classScope);
    });

    testWidgets('Friend chosen is what the design draws', (tester) async {
      await _pump(tester);
      expect(_chosen(tester), LeaderboardScope.friend);
    });

    testWidgets('a tap on another chip says which', (tester) async {
      final chosen = <LeaderboardScope>[];
      await _pump(tester, onScopeSelected: chosen.add);
      await tester.tap(_chip(LeaderboardScope.classScope));
      await tester.tap(_chip(LeaderboardScope.link));
      expect(chosen, [LeaderboardScope.classScope, LeaderboardScope.link]);
    });

    testWidgets('a tap on the chosen chip says nothing', (tester) async {
      final chosen = <LeaderboardScope>[];
      await _pump(tester, onScopeSelected: chosen.add);
      await tester.tap(_chip(LeaderboardScope.friend));
      expect(chosen, isEmpty);
    });

    testWidgets('are there while the rows load, fail or are empty', (
      tester,
    ) async {
      for (final status in ResultsLeaderboardStatus.values) {
        await _pump(
          tester,
          status: status,
          entries: status == ResultsLeaderboardStatus.ready
              ? const []
              : sampleLeaderboard,
        );
        for (final scope in LeaderboardScope.values) {
          expect(_chip(scope), findsOneWidget, reason: '$status $scope');
        }
        expect(find.text('Class leaderboard'), findsOneWidget);
        expect(find.text('View all'), findsOneWidget);
      }
    });
  });

  group('ResultsLeaderboard: "View all"', () {
    testWidgets('a tap on it opens the full leaderboard', (tester) async {
      var opened = 0;
      await _pump(tester, onViewAll: () => opened++);
      await tester.tap(find.text('View all'));
      expect(opened, 1);
    });

    testWidgets('the whole line at the end of the heading takes the tap', (
      tester,
    ) async {
      var opened = 0;
      await _pump(tester, onViewAll: () => opened++);
      final link = tester.getRect(find.text('View all'));
      await tester.tapAt(Offset(link.center.dx, link.top - 10));
      await tester.tapAt(Offset(link.center.dx, link.bottom + 10));
      expect(opened, 2);
    });

    testWidgets('is a link for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester.getSemantics(find.text('View all')),
        isSemantics(label: 'View all', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('the heading is a heading', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester.getSemantics(find.text('Class leaderboard')),
        isSemantics(label: 'Class leaderboard', isHeader: true),
      );
      handle.dispose();
    });
  });

  group('ResultsLeaderboard: the rows of the section', () {
    testWidgets('while they load: a loader, no rows, no footnote', (
      tester,
    ) async {
      await _pump(
        tester,
        status: ResultsLeaderboardStatus.loading,
        entries: const [],
      );
      expect(find.byType(AppLoader), findsOneWidget);
      expect(_rows, findsNothing);
      expect(find.text('First attempt counts for ranking'), findsNothing);
      expect(find.byType(ErrorState), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
      // Under the chips.
      expect(
        tester.getRect(find.byType(AppLoader)).top,
        greaterThan(tester.getRect(_chip(LeaderboardScope.friend)).bottom),
      );
    });

    testWidgets('when they failed: an error with its retry', (tester) async {
      var retries = 0;
      await _pump(
        tester,
        status: ResultsLeaderboardStatus.failed,
        entries: const [],
        onRetry: () => retries++,
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(_rows, findsNothing);
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text('First attempt counts for ranking'), findsNothing);

      await tester.tap(find.text('Try again'));
      expect(retries, 1);
    });

    testWidgets('when nobody is ranked: the provisional empty state', (
      tester,
    ) async {
      await _pump(tester, entries: const []);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No rankings yet'), findsOneWidget);
      expect(
        find.text('Scores for this quiz will show up here.'),
        findsOneWidget,
      );
      expect(_rows, findsNothing);
      expect(find.text('First attempt counts for ranking'), findsNothing);
      expect(find.byType(AppLoader), findsNothing);
    });

    testWidgets('rows that are on their way are not shown under a loader', (
      tester,
    ) async {
      // Entries left over from the chip before are not drawn while loading.
      await _pump(tester, status: ResultsLeaderboardStatus.loading);
      expect(_rows, findsNothing);
    });

    testWidgets('a section with one row shows it and the footnote', (
      tester,
    ) async {
      await _pump(tester, entries: [sampleLeaderboard.last]);
      expect(_rows, findsOneWidget);
      expect(find.text('First attempt counts for ranking'), findsOneWidget);
    });
  });

  group('ResultsLeaderboard: the user\'s row', () {
    testWidgets('is the one button, and says which row it is', (tester) async {
      final taps = <LeaderboardEntry>[];
      await _pump(tester, onYouTap: taps.add);
      await tester.tap(_rows.at(3));
      expect(taps, hasLength(1));
      expect(taps.single.name, 'Owl_4821');
      expect(taps.single.isYou, isTrue);
    });

    testWidgets('screen readers hear what the row does', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, onYouTap: (_) {});
      expect(
        tester.getSemantics(_rows.at(3)),
        isSemantics(
          label: 'Rank 4, Owl_4821, You, 6:59, 80%, 16 of 20 correct',
          hint: 'Choose how you appear in rankings',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(ResultsLeaderboard.youHint, 'Choose how you appear in rankings');
      handle.dispose();
    });

    testWidgets('the other rows take no taps', (tester) async {
      final taps = <LeaderboardEntry>[];
      await _pump(tester, onYouTap: taps.add);
      for (var i = 0; i < 3; i++) {
        // Nothing in them takes a tap, so the tap hits nothing.
        await tester.tap(_rows.at(i), warnIfMissed: false);
      }
      expect(taps, isEmpty);
      for (var i = 0; i < 4; i++) {
        expect(
          tester.widget<ResultsLeaderboardRow>(_rows.at(i)).onTap,
          i == 3 ? isNotNull : isNull,
          reason: 'row $i',
        );
      }
    });

    testWidgets('without onYouTap not even that row is a button', (
      tester,
    ) async {
      await _pump(tester);
      expect(tester.widget<ResultsLeaderboardRow>(_rows.at(3)).onTap, isNull);
    });

    testWidgets('rows without the user have no button at all', (tester) async {
      await _pump(
        tester,
        entries: sampleLeaderboard.take(3).toList(),
        onYouTap: (_) {},
      );
      for (final row in tester.widgetList<ResultsLeaderboardRow>(_rows)) {
        expect(row.onTap, isNull);
      }
    });
  });

  group('ResultsLeaderboard: narrow and large', () {
    for (final width in [328.0, _width]) {
      for (final scale in [1.0, largeText]) {
        testWidgets('every state fits at $width, text ×$scale', (tester) async {
          for (final status in ResultsLeaderboardStatus.values) {
            await _pump(
              tester,
              status: status,
              width: width,
              textScale: scale,
              entries: status == ResultsLeaderboardStatus.ready
                  ? sampleLeaderboard
                  : const [],
            );
            expect(tester.takeException(), isNull, reason: '$status');
          }
          await _pump(
            tester,
            entries: const [],
            width: width,
            textScale: scale,
          );
          expect(tester.takeException(), isNull, reason: 'empty');
        });

        testWidgets('the chips keep to their line at $width, text ×$scale', (
          tester,
        ) async {
          await _pump(tester, width: width, textScale: scale);
          final tops = {
            for (final scope in LeaderboardScope.values)
              tester.getRect(_chip(scope)).top,
          };
          expect(tops, hasLength(1), reason: 'side by side');
          expect(
            tester.getRect(_chip(LeaderboardScope.link)).right,
            closeTo(width, 0.5),
          );
        });
      }
    }

    testWidgets('the heading is cut before it pushes "View all" away', (
      tester,
    ) async {
      // Nothing under the heading: rows have no room at this width.
      await _pump(
        tester,
        width: 150,
        textScale: largeText,
        status: ResultsLeaderboardStatus.loading,
        entries: const [],
      );
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('View all')).right, closeTo(150, 0.5));
      expect(
        tester.getRect(find.text('Class leaderboard')).right,
        lessThan(tester.getRect(find.text('View all')).left),
      );
    });
  });
}
