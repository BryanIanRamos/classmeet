import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/features/play/presentation/widgets/results_identity_tag.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

final _tag = find.byType(ResultsIdentityTag);

Future<void> _pump(
  WidgetTester tester,
  ResultsIdentityTagKind kind, {
  double textScale = 1,
}) => pumpResultsWidget(
  tester,
  Row(children: [ResultsIdentityTag(kind: kind)]),
  textScale: textScale,
);

BoxDecoration _decoration(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find.descendant(of: _tag, matching: find.byType(DecoratedBox)),
            )
            .decoration
        as BoxDecoration;

void main() {
  setUpAll(loadAppFonts);

  group('ResultsIdentityTag: the kinds (spec 132, "Frame 1312")', () {
    testWidgets('Nickname: a Sage-500 pill with a Sage-50 label', (
      tester,
    ) async {
      await _pump(tester, ResultsIdentityTagKind.nickname);
      expect(find.text('Nickname'), findsOneWidget);
      expect(_decoration(tester).color, AppColors.sage500);
      expect(styleOf(tester, 'Nickname').color, AppColors.sage50);
    });

    testWidgets('Anonymous: a Sage-500 pill with a Sage-50 label', (
      tester,
    ) async {
      await _pump(tester, ResultsIdentityTagKind.anonymous);
      expect(find.text('Anonymous'), findsOneWidget);
      expect(_decoration(tester).color, AppColors.sage500);
      expect(styleOf(tester, 'Anonymous').color, AppColors.sage50);
    });

    testWidgets('You: a Sprout-500 pill with a Sprout-50 label', (
      tester,
    ) async {
      await _pump(tester, ResultsIdentityTagKind.you);
      expect(find.text('You'), findsOneWidget);
      expect(_decoration(tester).color, AppColors.sprout500);
      expect(styleOf(tester, 'You').color, AppColors.sprout50);
    });

    testWidgets('every kind says its label', (tester) async {
      expect(
        [for (final kind in ResultsIdentityTagKind.values) kind.label],
        ['Nickname', 'Anonymous', 'You'],
      );
    });
  });

  group('ResultsIdentityTag: the shape', () {
    testWidgets(
      'the label is C3 Bold, not the design\'s 6/14 (INC-7, INC-33)',
      (tester) async {
        await _pump(tester, ResultsIdentityTagKind.nickname);
        final style = styleOf(tester, 'Nickname');
        expect(style.fontSize, AppTypography.c3Bold.fontSize);
        expect(style.fontSize, 10);
        expect(style.fontWeight, FontWeight.w700);
        expect(style.height, AppTypography.c3Bold.height);
        expect(style.fontFamily, AppTypography.jakarta);
      },
    );

    testWidgets('a fully rounded pill as tall as the C3 line, 14', (
      tester,
    ) async {
      await _pump(tester, ResultsIdentityTagKind.nickname);
      expect(
        _decoration(tester).borderRadius,
        const BorderRadius.all(Radius.circular(AppRadii.xxl)),
      );
      expect(tester.getSize(_tag).height, closeTo(14, 0.5), reason: 'spec: 14');
    });

    testWidgets('has 4 at each side of its label and is as wide as that', (
      tester,
    ) async {
      await _pump(tester, ResultsIdentityTagKind.you);
      final label = tester.getSize(find.text('You'));
      expect(ResultsIdentityTag.padding, 4);
      expect(tester.getSize(_tag).width, closeTo(label.width + 8, 0.5));
      // Longer labels make wider pills.
      await _pump(tester, ResultsIdentityTagKind.anonymous);
      final anonymous = tester.getSize(_tag).width;
      await _pump(tester, ResultsIdentityTagKind.you);
      expect(anonymous, greaterThan(tester.getSize(_tag).width));
    });

    testWidgets('grows with the text size and stays one line', (tester) async {
      await _pump(
        tester,
        ResultsIdentityTagKind.anonymous,
        textScale: largeText,
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_tag).height, closeTo(14 * largeText, 1));
      final text = tester.widget<Text>(find.text('Anonymous'));
      expect(text.maxLines, 1);
      expect(text.softWrap, isFalse);
    });
  });
}
