import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/features/play/presentation/widgets/results_headline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

final _headline = find.byType(ResultsHeadline);

Future<void> _pump(
  WidgetTester tester, {
  int studyPoints = 8,
  int xp = 40,
  double width = 394,
  double textScale = 1,
}) => pumpResultsWidget(
  tester,
  ResultsHeadline(studyPoints: studyPoints, xp: xp),
  width: width,
  textScale: textScale,
);

/// The pill that holds [text]: its nearest decorated box.
Finder _chip(String text) => find
    .ancestor(of: find.text(text), matching: find.byType(DecoratedBox))
    .first;

BoxDecoration _decoration(WidgetTester tester, String text) =>
    tester.widget<DecoratedBox>(_chip(text)).decoration as BoxDecoration;

void main() {
  setUpAll(loadAppFonts);

  group('ResultsHeadline: the words (spec 132, "Frame 1265")', () {
    testWidgets('says the design\'s message, whatever the score', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Nice work!'), findsOneWidget);
      expect(
        find.text("You're making progress. Keep it going!"),
        findsOneWidget,
      );
      expect(ResultsHeadline.title, 'Nice work!');
      // The same words with nothing earned (GAP-38).
      await _pump(tester, studyPoints: 0, xp: 0);
      expect(find.text('Nice work!'), findsOneWidget);
    });

    testWidgets('the title is S1, the line B3 Grey-500, both centred', (
      tester,
    ) async {
      await _pump(tester);
      expectToken(
        styleOf(tester, 'Nice work!'),
        AppTypography.s1,
        AppColors.grey900,
      );
      expectToken(
        styleOf(tester, "You're making progress. Keep it going!"),
        AppTypography.b3,
        AppColors.grey500,
      );
      for (final text in [
        'Nice work!',
        "You're making progress. Keep it going!",
      ]) {
        expect(
          tester.widget<Text>(find.text(text)).textAlign,
          TextAlign.center,
        );
      }
    });

    testWidgets('the title is a heading for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester.getSemantics(find.text('Nice work!')),
        isSemantics(label: 'Nice work!', isHeader: true),
      );
      handle.dispose();
    });

    test('the chips read "+8 study points" and "+40 XP"', () {
      expect(ResultsHeadline.studyPointsLabel(8), '+8 study points');
      expect(ResultsHeadline.studyPointsLabel(10), '+10 study points');
      expect(ResultsHeadline.studyPointsLabel(1), '+1 study point');
      expect(ResultsHeadline.xpLabel(40), '+40 XP');
      expect(ResultsHeadline.xpLabel(1), '+1 XP');
    });
  });

  group('ResultsHeadline: the reward chips', () {
    testWidgets('study points: Sprout-300 with a Sprout-900 star and label', (
      tester,
    ) async {
      await _pump(tester);
      expect(_decoration(tester, '+8 study points').color, AppColors.sprout300);
      expect(styleOf(tester, '+8 study points').color, AppColors.sprout900);
      final star = tester.widget<Icon>(find.byIcon(AppIcons.star));
      expect(star.size, 16);
      expect(star.color, AppColors.sprout900);
    });

    testWidgets('XP: Talon-300 with a Talon-700 bolt and label', (
      tester,
    ) async {
      await _pump(tester);
      expect(_decoration(tester, '+40 XP').color, AppColors.talon300);
      expect(styleOf(tester, '+40 XP').color, AppColors.talon700);
      final bolt = tester.widget<Icon>(find.byIcon(AppIcons.zap));
      expect(bolt.size, 16);
      expect(bolt.color, AppColors.talon700);
    });

    testWidgets('the labels are C3, the pills radius 12', (tester) async {
      await _pump(tester);
      for (final text in ['+8 study points', '+40 XP']) {
        final style = styleOf(tester, text);
        expect(style.fontSize, AppTypography.c3.fontSize, reason: text);
        expect(style.fontWeight, AppTypography.c3.fontWeight, reason: text);
        expect(
          _decoration(tester, text).borderRadius,
          const BorderRadius.all(Radius.circular(AppRadii.sm)),
          reason: text,
        );
      }
    });

    testWidgets('are 24 tall, as wide as the design, 12 apart, centred', (
      tester,
    ) async {
      await _pump(tester);
      final points = tester.getRect(_chip('+8 study points'));
      final xp = tester.getRect(_chip('+40 XP'));
      expect(points.height, closeTo(24, 0.5));
      expect(xp.height, closeTo(24, 0.5));
      expect(points.width, closeTo(109, 2), reason: 'spec: 109');
      expect(xp.width, closeTo(70, 2), reason: 'spec: 70');
      expect(xp.left - points.right, closeTo(12, 0.5));
      final row = Rect.fromLTRB(points.left, points.top, xp.right, xp.bottom);
      expect(row.center.dx, closeTo(394 / 2, 0.5), reason: 'centred');
    });

    testWidgets('sit 12 under the message: the block is 84 tall', (
      tester,
    ) async {
      await _pump(tester);
      final message = tester.getRect(
        find.text("You're making progress. Keep it going!"),
      );
      expect(
        tester.getRect(_chip('+8 study points')).top - message.bottom,
        closeTo(12, 0.5),
      );
      expect(tester.getSize(_headline).height, closeTo(84, 0.5));
      expect(tester.getRect(find.text('Nice work!')).height, closeTo(28, 0.5));
    });

    testWidgets('an amount of nothing has no chip', (tester) async {
      await _pump(tester, studyPoints: 0);
      expect(find.text('+0 study points'), findsNothing);
      expect(find.byIcon(AppIcons.star), findsNothing);
      expect(find.text('+40 XP'), findsOneWidget);

      await _pump(tester, xp: 0);
      expect(find.text('+0 XP'), findsNothing);
      expect(find.byIcon(AppIcons.zap), findsNothing);
      expect(find.text('+8 study points'), findsOneWidget);
    });

    testWidgets('with nothing earned the row of chips is gone', (tester) async {
      await _pump(tester, studyPoints: 0, xp: 0);
      expect(find.byType(Icon), findsNothing);
      expect(find.byType(Wrap), findsNothing);
      expect(tester.getSize(_headline).height, closeTo(48, 0.5));
    });

    testWidgets('a lone chip is centred', (tester) async {
      await _pump(tester, studyPoints: 0);
      expect(tester.getRect(_chip('+40 XP')).center.dx, closeTo(394 / 2, 0.5));
    });
  });

  group('ResultsHeadline: narrow and large', () {
    for (final width in [328.0, 394.0]) {
      for (final scale in [1.0, largeText]) {
        testWidgets('fits at $width, text ×$scale', (tester) async {
          await _pump(tester, width: width, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(tester.getSize(_headline).width, width);
        });
      }
    }

    testWidgets('the chips go on a second line when they do not fit', (
      tester,
    ) async {
      await _pump(tester, width: 200, textScale: largeText);
      expect(tester.takeException(), isNull);
      final points = tester.getRect(_chip('+8 study points'));
      final xp = tester.getRect(_chip('+40 XP'));
      expect(xp.top, greaterThan(points.bottom - 0.5), reason: 'under it');
      expect(xp.top - points.bottom, closeTo(8, 0.5), reason: 'lines 8 apart');
    });

    testWidgets('the lines wrap and stay centred', (tester) async {
      await _pump(tester, width: 200, textScale: largeText);
      expect(tester.takeException(), isNull);
      expect(
        tester
            .getRect(find.text("You're making progress. Keep it going!"))
            .width,
        lessThanOrEqualTo(200 - 32 + 0.5),
        reason: '16 at each side',
      );
    });
  });
}
