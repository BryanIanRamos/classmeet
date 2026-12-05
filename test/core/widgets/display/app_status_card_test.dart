import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

Future<void> pump(WidgetTester tester, Widget child, {double width = 380}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

BoxDecoration decoration(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.byType(AppStatusCard),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('matches AH1 "Introduction": insets, rows, icon corner', (
    tester,
  ) async {
    await pump(
      tester,
      const AppStatusCard(
        eyebrow: 'CARAGA STATE UNIVERSITY',
        title: 'Continue with Carsu',
        body: 'Sign in on your school site.',
        icon: AppIcons.circleUser,
      ),
    );
    final origin = tester.getTopLeft(find.byType(AppStatusCard));
    expect(
      tester.getTopLeft(find.text('CARAGA STATE UNIVERSITY')) - origin,
      const Offset(16, 14),
    );
    // Eyebrow 16, gap 7, title 28, gap 7: the body starts at 14 + 58.
    expect(
      tester.getTopLeft(find.text('Sign in on your school site.')).dy -
          origin.dy,
      14 + 16 + 7 + 28 + 7,
    );
    // One-line body: 14 + 16 + 7 + 28 + 7 + 20 + 14.
    expect(tester.getSize(find.byType(AppStatusCard)).height, 106);
    final icon = tester.getRect(find.byKey(const ValueKey('status-card-icon')));
    expect(icon.size, const Size(22, 22));
    expect(icon.top - origin.dy, 12);
    expect(origin.dx + 380 - icon.right, 18);
    expect(
      tester.widget<Icon>(find.byIcon(AppIcons.circleUser)).color,
      AppColors.sage500,
    );

    final eyebrow = tester.widget<Text>(find.text('CARAGA STATE UNIVERSITY'));
    expect(eyebrow.style!.fontSize, AppTypography.c2.fontSize);
    final title = tester.widget<Text>(find.text('Continue with Carsu'));
    expect(title.style!.fontSize, AppTypography.h5.fontSize);
    expect(title.style!.color, AppColors.grey900);
    final d = decoration(tester);
    expect(d.color, AppColors.sage100);
    expect(d.borderRadius, BorderRadius.circular(16));
  });

  for (final (tone, fill) in [
    (AppStatusTone.sage, AppColors.sage100),
    (AppStatusTone.talon, AppColors.talon50),
    (AppStatusTone.sprout, AppColors.sprout50),
  ]) {
    testWidgets('tone ${tone.name} fills with its colour', (tester) async {
      await pump(tester, AppStatusCard(eyebrow: 'E', title: 'T', tone: tone));
      expect(decoration(tester).color, fill);
    });
  }

  testWidgets('without body or icon: eyebrow and title only', (tester) async {
    await pump(tester, const AppStatusCard(eyebrow: 'E', title: 'T'));
    expect(
      tester.getSize(find.byType(AppStatusCard)).height,
      14 + 16 + 7 + 28 + 14,
    );
    expect(find.byKey(const ValueKey('status-card-icon')), findsNothing);
  });

  testWidgets('the title is a header for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const AppStatusCard(eyebrow: 'E', title: 'Quiz saved'));
    expect(
      tester.getSemantics(find.text('Quiz saved')),
      matchesSemantics(label: 'Quiz saved', isHeader: true),
    );
    handle.dispose();
  });

  testWidgets('long texts wrap without overflow at 360dp', (tester) async {
    await pump(
      tester,
      AppStatusCard(
        eyebrow: 'A VERY LONG EYEBROW ' * 4,
        title: 'A title that wraps over more than one line ' * 2,
        body: 'Body text ' * 30,
        icon: AppIcons.trophy,
      ),
      width: 312,
    );
    expect(tester.takeException(), isNull);
  });
}
