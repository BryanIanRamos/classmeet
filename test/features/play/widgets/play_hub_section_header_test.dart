import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

final _header = find.byType(PlayHubSectionHeader);

Future<void> _pump(
  WidgetTester tester, {
  String title = 'Choose your game mode',
  String trailing = '4 modes',
  VoidCallback? onTrailingTap,
  double width = designWidth,
  double textScale = 1,
}) => pumpHubWidget(
  tester,
  PlayHubSectionHeader(
    title: title,
    trailing: trailing,
    onTrailingTap: onTrailingTap,
  ),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubSectionHeader (frame 122, "Frame 26")', () {
    testWidgets('a 24 tall line: the title first, the end text at the end', (
      tester,
    ) async {
      await _pump(tester);

      expect(tester.getSize(_header), const Size(designWidth, 24));
      final title = rectIn(tester, _header, find.text('Choose your game mode'));
      final end = rectIn(tester, _header, find.text('4 modes'));
      expect(title.left, 0);
      expect(end.right, designWidth);
      expect(end.left - title.right, greaterThanOrEqualTo(10));
      // Both are centred on the line.
      expect(title.center.dy, 12);
      expect(end.center.dy, 12);
    });

    testWidgets('the title is B2 Grey-900, the end text B3 Sage-500', (
      tester,
    ) async {
      await _pump(tester);

      final title = styleOf(tester, 'Choose your game mode');
      expect(title.fontSize, AppTypography.b2.fontSize);
      expect(title.fontWeight, AppTypography.b2.fontWeight);
      expect(title.color, AppColors.grey900);
      final end = styleOf(tester, '4 modes');
      expect(end.fontSize, AppTypography.b3.fontSize);
      expect(end.fontWeight, AppTypography.b3.fontWeight);
      expect(end.color, AppColors.sage500);
    });

    testWidgets('a count is plain text: no tap target', (tester) async {
      await _pump(tester);

      expect(
        find.descendant(of: _header, matching: find.byType(GestureDetector)),
        findsNothing,
      );
    });

    testWidgets('a link: only the end text takes the tap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        title: 'My quizzes',
        trailing: 'View all',
        onTrailingTap: () => taps++,
      );

      await tester.tap(find.text('My quizzes'));
      expect(taps, 0);
      await tester.tap(find.text('View all'));
      expect(taps, 1);
      // The target is the whole 24 tall line.
      final target = tester.getRect(
        find.descendant(of: _header, matching: find.byType(GestureDetector)),
      );
      expect(target.height, 24);
      expect(target.right, designWidth);
    });

    testWidgets('the link and the title are announced as such', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        title: 'My quizzes',
        trailing: 'View all',
        onTrailingTap: () {},
      );

      expect(
        tester.getSemantics(find.text('View all')),
        matchesSemantics(label: 'View all', isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.text('My quizzes')),
        matchesSemantics(label: 'My quizzes', isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('a long title ellipsizes before it pushes the end text out', (
      tester,
    ) async {
      await _pump(
        tester,
        title: 'A very long title that cannot possibly fit on this line',
        width: narrowWidth,
        textScale: largeText,
      );

      expect(tester.takeException(), isNull);
      final end = rectIn(tester, _header, find.text('4 modes'));
      expect(end.right, narrowWidth);
    });
  });
}
