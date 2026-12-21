import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/layout/status_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(428, 865),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: child));
}

const card = AppStatusCard(
  key: ValueKey('card'),
  eyebrow: 'CARAGA STATE UNIVERSITY',
  title: 'Continue with Carsu',
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('matches AH1: content 24/18, gaps 20 and 10, actions pinned', (
    tester,
  ) async {
    await pump(
      tester,
      StatusScaffold(
        title: 'School sign-in',
        onBack: () {},
        card: card,
        primaryLabel: 'Continue to Carsu',
        onPrimary: () {},
        secondaryLabel: 'Use email instead',
        onSecondary: () {},
        children: const [
          AppInfoRow(key: ValueKey('row1'), title: 'School account'),
          AppInfoRow(key: ValueKey('row2'), title: 'Second'),
        ],
      ),
    );
    final cardRect = tester.getRect(find.byKey(const ValueKey('card')));
    // Bar 48, then 18 down and 24 in.
    expect(cardRect.topLeft, const Offset(24, 48 + 18));
    expect(cardRect.width, 380);
    final row1 = tester.getRect(find.byKey(const ValueKey('row1')));
    final row2 = tester.getRect(find.byKey(const ValueKey('row2')));
    expect(row1.top - cardRect.bottom, 20);
    expect(row2.top - row1.bottom, 10);

    final primary = tester.getRect(
      find.byKey(const ValueKey('status-primary')),
    );
    final secondary = tester.getRect(
      find.byKey(const ValueKey('status-secondary')),
    );
    expect(primary.height, 48);
    expect(primary.left, 24);
    expect(primary.width, 380);
    expect(secondary.top - primary.bottom, 8);
    // 8 under the last button, then the 24 home-indicator area.
    expect(865 - secondary.bottom, 8 + 24);
    expect(find.text('School sign-in'), findsOneWidget);
  });

  testWidgets('primary is filled Sage, secondary outlined Plume', (
    tester,
  ) async {
    await pump(
      tester,
      StatusScaffold(
        title: 'T',
        card: card,
        primaryLabel: 'Go',
        onPrimary: () {},
        secondaryLabel: 'Other',
        onSecondary: () {},
      ),
    );
    final primary = tester.widget<AppButton>(
      find.byKey(const ValueKey('status-primary')),
    );
    expect(primary.style, AppButtonStyle.filled);
    expect(primary.tone, AppButtonTone.sage);
    expect(primary.size, AppButtonSize.large);
    final secondary = tester.widget<AppButton>(
      find.byKey(const ValueKey('status-secondary')),
    );
    expect(secondary.style, AppButtonStyle.outline);
    expect(secondary.tone, AppButtonTone.plume);
  });

  testWidgets('taps reach back, primary and secondary; null disables', (
    tester,
  ) async {
    final taps = <String>[];
    await pump(
      tester,
      StatusScaffold(
        title: 'T',
        onBack: () => taps.add('back'),
        card: card,
        primaryLabel: 'Go',
        onPrimary: () => taps.add('primary'),
        secondaryLabel: 'Other',
        onSecondary: () => taps.add('secondary'),
      ),
    );
    await tester.tap(find.byIcon(AppIcons.chevronLeft));
    await tester.tap(find.text('Go'));
    await tester.tap(find.text('Other'));
    expect(taps, ['back', 'primary', 'secondary']);

    await pump(
      tester,
      const StatusScaffold(title: 'T', card: card, primaryLabel: 'Go'),
    );
    await tester.tap(find.text('Go'));
    expect(
      tester
          .widget<AppButton>(find.byKey(const ValueKey('status-primary')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('a footer sits full width between the content and actions', (
    tester,
  ) async {
    await pump(
      tester,
      StatusScaffold(
        title: 'T',
        card: card,
        primaryLabel: 'Go',
        onPrimary: () {},
        footer: const SizedBox(key: ValueKey('footer'), height: 40),
      ),
    );
    final footer = tester.getRect(find.byKey(const ValueKey('footer')));
    final primary = tester.getRect(
      find.byKey(const ValueKey('status-primary')),
    );
    expect(footer.left, 0);
    expect(footer.width, 428);
    expect(primary.top - footer.bottom, 8);
  });

  testWidgets('no actions: no buttons, only the indicator area', (
    tester,
  ) async {
    await pump(tester, const StatusScaffold(title: 'T', card: card));
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('a long page scrolls without overflow at 360x640', (
    tester,
  ) async {
    await pump(
      tester,
      StatusScaffold(
        title: 'A long title for a narrow screen',
        card: card,
        primaryLabel: 'Go',
        onPrimary: () {},
        secondaryLabel: 'Other',
        onSecondary: () {},
        children: [
          for (var i = 0; i < 12; i++)
            AppInfoRow(title: 'Row $i', caption: 'Caption $i'),
        ],
      ),
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(Scrollable), findsOneWidget);
  });

  testWidgets('the page is white', (tester) async {
    await pump(tester, const StatusScaffold(title: 'T', card: card));
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(StatusScaffold),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, AppColors.white);
  });
}
