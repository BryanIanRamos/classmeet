import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_semantic_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/features/play/presentation/widgets/results_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

final _review = find.widgetWithText(AppButton, 'Review missed');
final _done = find.widgetWithText(AppButton, 'Done');

Future<void> _pump(
  WidgetTester tester, {
  VoidCallback? onReviewMissed,
  VoidCallback? onDone,
  double width = 372,
  double textScale = 1,
}) => pumpResultsWidget(
  tester,
  ResultsActions(
    onReviewMissed: onReviewMissed ?? () {},
    onDone: onDone ?? () {},
  ),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('ResultsActions: side by side (spec 132, "Frame 1244")', () {
    testWidgets('has Review missed as an outline and Done filled', (
      tester,
    ) async {
      await _pump(tester);
      final review = tester.widget<AppButton>(_review);
      final done = tester.widget<AppButton>(_done);
      expect(review.style, AppButtonStyle.outline);
      expect(review.tone, AppButtonTone.sage, reason: 'Sage-500, as drawn');
      expect(review.size, AppButtonSize.large);
      expect(done.style, AppButtonStyle.filled);
      expect(done.tone, AppButtonTone.sage);
      expect(done.size, AppButtonSize.large);
      expect(review.expand, isTrue);
      expect(done.expand, isTrue);
    });

    testWidgets('shares the width, 12 apart, 48 tall, Review missed first', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final review = tester.getRect(_review);
      final done = tester.getRect(_done);
      expect(review.height, closeTo(48, near));
      expect(done.height, closeTo(48, near));
      expect(review.width, closeTo((372 - 12) / 2, near), reason: 'spec: ~180');
      expect(done.width, closeTo((372 - 12) / 2, near));
      expect(done.left - review.right, closeTo(12, near));
      expect(review.left, closeTo(0, near));
      expect(done.right, closeTo(372, near));
      expect(review.top, closeTo(done.top, near));
    });

    testWidgets('the buttons call back, and only their own', (tester) async {
      var reviews = 0;
      var dones = 0;
      await _pump(
        tester,
        onReviewMissed: () => reviews++,
        onDone: () => dones++,
      );
      await tester.tap(_review);
      expect([reviews, dones], [1, 0]);
      await tester.tap(_done);
      expect([reviews, dones], [1, 1]);
    });

    testWidgets('the labels are as the design writes them', (tester) async {
      await _pump(tester);
      expect(find.text('Review missed'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(ResultsActions.reviewLabel, 'Review missed');
      expect(ResultsActions.doneLabel, 'Done');
      expect(
        tester
            .widget<AppButton>(_review)
            .buttonStyle(AppSemanticColors.light)
            .side!
            .resolve({})!
            .color,
        AppColors.sage500,
      );
    });

    testWidgets('fits half of the width of the smallest phone at normal text', (
      tester,
    ) async {
      // 360 less the 28 each side the buttons keep.
      await _pump(tester, width: 304);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_review).top, tester.getRect(_done).top);
      expect(tester.getRect(_review).width, closeTo((304 - 12) / 2, 0.5));
    });

    testWidgets('fits the design\'s phone at large text, still side by side', (
      tester,
    ) async {
      await _pump(tester, textScale: largeText);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_review).top, tester.getRect(_done).top);
    });
  });

  group('ResultsActions: stacked where the label does not fit', () {
    testWidgets(
      'large text on the smallest phone puts them one over the other',
      (tester) async {
        await _pump(tester, width: 304, textScale: largeText);
        expect(tester.takeException(), isNull);
        final review = tester.getRect(_review);
        final done = tester.getRect(_done);
        expect(review.width, closeTo(304, 0.5));
        expect(done.width, closeTo(304, 0.5));
        expect(review.left, done.left);
        expect(done.top - review.bottom, closeTo(12, 0.5));
        expect(review.top, lessThan(done.top), reason: 'the same order');
        expect(review.height, closeTo(48, 0.5));
        expect(done.height, closeTo(48, 0.5));
      },
    );

    testWidgets('the label is whole in the stacked button', (tester) async {
      await _pump(tester, width: 304, textScale: largeText);
      final label = tester.getRect(find.text('Review missed'));
      expect(label.width, lessThanOrEqualTo(304));
      final cut = find.descendant(
        of: _review,
        matching: find.text('Review missed'),
      );
      expect(cut, findsOneWidget);
    });

    testWidgets('the stacked buttons call back too', (tester) async {
      var reviews = 0;
      var dones = 0;
      await _pump(
        tester,
        width: 304,
        textScale: largeText,
        onReviewMissed: () => reviews++,
        onDone: () => dones++,
      );
      await tester.tap(_review);
      await tester.tap(_done);
      expect([reviews, dones], [1, 1]);
    });

    testWidgets('narrower still, even at normal text', (tester) async {
      await _pump(tester, width: 240);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(_done).top,
        greaterThan(tester.getRect(_review).bottom),
      );
    });
  });
}
