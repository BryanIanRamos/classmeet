import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

Future<void> pump(WidgetTester tester, Widget child, {double width = 380}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('matches AH1 "School account": 69 tall, border laid out', (
    tester,
  ) async {
    await pump(
      tester,
      const AppInfoRow(
        title: 'School account',
        caption: 'Use the email and password provided by CSU.',
      ),
    );
    final origin = tester.getTopLeft(find.byType(AppInfoRow));
    // Border 1 + padding 12 / 14.
    expect(
      tester.getTopLeft(find.text('School account')) - origin,
      const Offset(15, 13),
    );
    expect(tester.getSize(find.byType(AppInfoRow)).height, 69);
    final title = tester.widget<Text>(find.text('School account'));
    expect(title.style!.fontSize, AppTypography.s2.fontSize);
    expect(title.style!.color, AppColors.grey900);
    final caption = tester.widget<Text>(
      find.text('Use the email and password provided by CSU.'),
    );
    expect(caption.style!.fontSize, AppTypography.c1.fontSize);
    expect(caption.style!.color, AppColors.grey500);
    final d =
        tester.widget<DecoratedBox>(find.byType(DecoratedBox).first).decoration
            as BoxDecoration;
    expect(d.color, AppColors.grey50);
    expect(d.border, Border.all(color: AppColors.grey300));
    expect(d.borderRadius, BorderRadius.circular(16));
  });

  testWidgets('a tappable row ends in "  ›" and fires onTap', (tester) async {
    var taps = 0;
    await pump(
      tester,
      AppInfoRow(
        title: 'Week 1: Computer Basics',
        caption: 'ITE13 · 40% read',
        onTap: () => taps++,
      ),
    );
    expect(find.text('Week 1: Computer Basics  ›'), findsOneWidget);
    await tester.tap(find.byType(AppInfoRow));
    expect(taps, 1);
  });

  testWidgets('a plain row is not a button', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const AppInfoRow(title: 'Plain', caption: 'Text'));
    expect(find.text('Plain  ›'), findsNothing);
    expect(
      find.bySemanticsLabel('Plain, Text'),
      findsNothing,
      reason: 'only a tappable row merges into one button label',
    );
    handle.dispose();
  });

  testWidgets('a tappable row reads as one button', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, AppInfoRow(title: 'Quiz', caption: '20', onTap: () {}));
    expect(
      tester.getSemantics(find.byType(AppInfoRow)),
      matchesSemantics(label: 'Quiz, 20', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('title only, and a child under the caption', (tester) async {
    await pump(tester, const AppInfoRow(title: 'Only'));
    // 1 + 12 + 24 + 12 + 1.
    expect(tester.getSize(find.byType(AppInfoRow)).height, 50);
    await pump(
      tester,
      const AppInfoRow(
        title: 'T',
        caption: 'C',
        child: SizedBox(key: ValueKey('extra'), height: 10),
      ),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('extra'))).dy -
          tester.getBottomLeft(find.text('C')).dy,
      8,
    );
  });

  testWidgets('long texts wrap without overflow at 360dp', (tester) async {
    await pump(
      tester,
      AppInfoRow(
        title: 'Long title ' * 10,
        caption: 'Long caption ' * 20,
        onTap: () {},
      ),
      width: 312,
    );
    expect(tester.takeException(), isNull);
  });
}
