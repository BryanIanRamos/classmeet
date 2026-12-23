import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/features/play/presentation/widgets/results_comparison_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

final _card = find.byType(ResultsComparisonCard);
final _bar = find.byType(AppProgressBar);

/// The design's two attempts: 12/20 before 16/20.
final _before = finishedAttempt(id: 'before', correct: 12);
final _after = finishedAttempt(id: 'after');

Future<void> _pump(
  WidgetTester tester, {
  Attempt? attempt,
  Attempt? previous,
  bool noPrevious = false,
  double width = 394,
  double textScale = 1,
}) => pumpResultsWidget(
  tester,
  ResultsComparisonCard(
    attempt: attempt ?? _after,
    previous: noPrevious ? null : previous ?? _before,
  ),
  width: width,
  textScale: textScale,
);

/// The outer box of the card: the one with the outline.
BoxDecoration _decoration(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(of: _card, matching: find.byType(DecoratedBox))
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  setUpAll(loadAppFonts);

  group('ResultsComparisonCard: the design (spec 132, "Frame 1266")', () {
    testWidgets('says both attempts with their scores', (tester) async {
      await _pump(tester);
      expect(find.text('Previous attempt'), findsOneWidget);
      expect(find.text('12/20 · 60%'), findsOneWidget);
      expect(find.text('This attempt'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(
        find.text('+20 percentage points since last time'),
        findsOneWidget,
      );
    });

    testWidgets(
      'the previous attempt is C3 Grey-500, this one C3 Medium Sprout-900',
      (tester) async {
        await _pump(tester);
        for (final text in ['Previous attempt', '12/20 · 60%']) {
          expectToken(
            styleOf(tester, text),
            AppTypography.c3,
            AppColors.grey500,
          );
        }
        for (final text in ['This attempt', '16/20 · 80%']) {
          expectToken(
            styleOf(tester, text),
            AppTypography.c3Medium,
            AppColors.sprout900,
          );
        }
      },
    );

    testWidgets(
      'the line under the bar is C1 Sprout-700 with a trending-up icon',
      (tester) async {
        await _pump(tester);
        expectToken(
          styleOf(tester, '+20 percentage points since last time'),
          AppTypography.c1,
          AppColors.sprout700,
        );
        final icon = tester.widget<Icon>(find.byIcon(AppIcons.trendingUp));
        expect(icon.size, 16);
        expect(icon.color, AppColors.sprout700);
      },
    );

    testWidgets('is a Sprout-300 outline of radius 16 on a Sprout fade', (
      tester,
    ) async {
      await _pump(tester);
      final decoration = _decoration(tester);
      expect(
        (decoration.border! as Border).top,
        const BorderSide(color: AppColors.sprout300),
      );
      expect(
        decoration.borderRadius,
        const BorderRadius.all(Radius.circular(AppRadii.md)),
      );
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.topCenter);
      expect(gradient.end, Alignment.bottomCenter);
      expect(gradient.colors, [AppColors.sprout50, AppColors.sprout100]);
    });

    testWidgets('the cloud art covers the fade', (tester) async {
      await _pump(tester);
      final art = _decoration(tester).image!;
      expect(
        ((art.image as AssetImage).assetName, art.fit),
        (AppImages.playAttemptCard.path, BoxFit.cover),
      );
    });
  });

  group('ResultsComparisonCard: the bar', () {
    testWidgets('shows the true share of this attempt, square-ended', (
      tester,
    ) async {
      await _pump(tester);
      final bar = tester.widget<AppProgressBar>(_bar);
      // Not the design's five segments at "40 %" (INC-34).
      expect(bar.value, closeTo(0.8, 1e-9));
      expect(bar.segments, isNull);
      expect(bar.flatFill, isTrue);
      expect(bar.color, AppColors.sprout700);
      expect(bar.trackColor, AppColors.sprout300);
      expect(bar.height, 8);
    });

    testWidgets('the fill is 80 % of the bar', (tester) async {
      await _pump(tester);
      final bar = tester.getSize(_bar);
      final fill = tester.getSize(find.byKey(const ValueKey('progress-fill')));
      expect(bar.width, closeTo(352, 0.5), reason: 'spec: 352');
      expect(fill.width, closeTo(352 * 0.8, 0.5));
      expect(fill.height, 8);
    });

    testWidgets('follows this attempt, not the previous one', (tester) async {
      await _pump(
        tester,
        attempt: finishedAttempt(correct: 5),
        previous: _after,
      );
      expect(tester.widget<AppProgressBar>(_bar).value, closeTo(0.25, 1e-9));
      await _pump(
        tester,
        attempt: finishedAttempt(correct: 20),
        noPrevious: true,
      );
      expect(tester.widget<AppProgressBar>(_bar).value, 1);
    });

    testWidgets('an attempt with no questions has an empty bar', (
      tester,
    ) async {
      await _pump(tester, attempt: finishedAttempt(correct: 0, total: 0));
      expect(tester.widget<AppProgressBar>(_bar).value, 0);
      expect(find.text('0/0 · 0%'), findsOneWidget);
    });

    testWidgets('screen readers hear what it is and its percent', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester.getSemantics(_bar),
        isSemantics(label: 'This attempt', value: '80%'),
      );
      handle.dispose();
    });
  });

  group('ResultsComparisonCard: geometry', () {
    testWidgets('is 118 tall at the design\'s 394 wide', (tester) async {
      await _pump(tester);
      expect(tester.getSize(_card).width, 394);
      expect(tester.getSize(_card).height, closeTo(118, 0.5));
    });

    testWidgets('keeps 21 round the content (1 outline, 20 padding)', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final previous = rectIn(tester, _card, find.text('Previous attempt'));
      final current = rectIn(tester, _card, find.text('This attempt'));
      final bar = rectIn(tester, _card, _bar);
      final line = rectIn(
        tester,
        _card,
        find.text('+20 percentage points since last time'),
      );
      expect(previous.left, closeTo(21, near));
      expect(previous.top, closeTo(21, near));
      expect(current.right, closeTo(394 - 21, near));
      expect(bar.left, closeTo(21, near));
      expect(bar.right, closeTo(394 - 21, near));
      expect(line.bottom, closeTo(118 - 21, near));
    });

    testWidgets('the parts are 8 apart: labels, bar (with 4 round it), line', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final value = rectIn(tester, _card, find.text('12/20 · 60%'));
      final bar = rectIn(tester, _card, _bar);
      final icon = rectIn(tester, _card, find.byIcon(AppIcons.trendingUp));
      final line = rectIn(
        tester,
        _card,
        find.text('+20 percentage points since last time'),
      );
      expect(bar.top - value.bottom, closeTo(8 + 4, near));
      expect(bar.height, closeTo(8, near));
      expect(line.top - bar.bottom, closeTo(4 + 8, near));
      // The icon, then the words 4 later.
      expect(icon.left, closeTo(21, near));
      expect(line.left - icon.right, closeTo(4, near));
    });

    testWidgets('the labels are at the two ends, each over its score', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final previous = tester.getRect(find.text('Previous attempt'));
      final previousScore = tester.getRect(find.text('12/20 · 60%'));
      final current = tester.getRect(find.text('This attempt'));
      final currentScore = tester.getRect(find.text('16/20 · 80%'));
      expect(previousScore.left, closeTo(previous.left, near));
      expect(previousScore.top, closeTo(previous.bottom, near));
      expect(currentScore.right, closeTo(current.right, near));
      expect(currentScore.top, closeTo(current.bottom, near));
      expect(current.left, greaterThan(previous.right));
    });
  });

  group('ResultsComparisonCard: what is not designed (GAP-38)', () {
    testWidgets('a first attempt shows itself alone, at the start', (
      tester,
    ) async {
      await _pump(tester, noPrevious: true);
      expect(find.text('Previous attempt'), findsNothing);
      expect(find.text('This attempt'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(find.byIcon(AppIcons.trendingUp), findsNothing);
      expect(find.textContaining('percentage point'), findsNothing);
      expect(
        rectIn(tester, _card, find.text('This attempt')).left,
        closeTo(21, 0.5),
      );
      expect(tester.getSize(_card).height, closeTo(21 + 28 + 8 + 16 + 21, 0.5));
      expect(tester.widget<AppProgressBar>(_bar).value, closeTo(0.8, 1e-9));
    });

    testWidgets('a lower score has no line of points', (tester) async {
      await _pump(tester, attempt: _before, previous: _after);
      expect(find.text('Previous attempt'), findsOneWidget);
      expect(find.text('16/20 · 80%'), findsOneWidget);
      expect(find.text('12/20 · 60%'), findsOneWidget);
      expect(find.byIcon(AppIcons.trendingUp), findsNothing);
      expect(find.textContaining('percentage point'), findsNothing);
      expect(tester.getSize(_card).height, closeTo(21 + 28 + 8 + 16 + 21, 0.5));
    });

    testWidgets('the same score has no line of points either', (tester) async {
      await _pump(tester, attempt: _after, previous: _after);
      expect(find.byIcon(AppIcons.trendingUp), findsNothing);
      expect(find.textContaining('percentage point'), findsNothing);
    });

    test('the improvement is the points above the previous attempt', () {
      int? improvement(Attempt attempt, Attempt? previous) =>
          ResultsComparisonCard(
            attempt: attempt,
            previous: previous,
          ).improvement;
      expect(improvement(_after, _before), 20);
      expect(improvement(_before, _after), isNull);
      expect(improvement(_after, _after), isNull);
      expect(improvement(_after, null), isNull);
      expect(
        improvement(
          finishedAttempt(correct: 80, total: 100),
          finishedAttempt(correct: 79, total: 100),
        ),
        1,
      );
    });

    test('the line says point for one and points for more', () {
      expect(
        ResultsComparisonCard.improvementLabel(20),
        '+20 percentage points since last time',
      );
      expect(
        ResultsComparisonCard.improvementLabel(1),
        '+1 percentage point since last time',
      );
    });

    testWidgets('one point reads in the singular', (tester) async {
      await _pump(
        tester,
        attempt: finishedAttempt(correct: 80, total: 100),
        previous: finishedAttempt(correct: 79, total: 100),
      );
      expect(find.text('+1 percentage point since last time'), findsOneWidget);
    });
  });

  group('ResultsComparisonCard: narrow and large', () {
    for (final width in [328.0, 394.0]) {
      for (final scale in [1.0, largeText]) {
        testWidgets('fits at $width, text ×$scale', (tester) async {
          await _pump(tester, width: width, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(tester.getSize(_card).width, width);
          await _pump(tester, noPrevious: true, width: width, textScale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('the line of points wraps at large text', (tester) async {
      await _pump(tester, width: 250, textScale: largeText);
      expect(tester.takeException(), isNull);
      final line = tester.getRect(
        find.text('+20 percentage points since last time'),
      );
      expect(line.height, greaterThan(16 * largeText), reason: 'two lines');
    });
  });
}
