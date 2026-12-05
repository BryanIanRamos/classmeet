import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/display/app_list_row.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/coming_soon_screen.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Provisional (GAP-07) settings page: a notice, links to Terms and Privacy
/// Policy, and a static version row.

final _back = find.bySemanticsLabel('Back');

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(428, 926),
  double textScale = 1,
  String location = Routes.settings,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  // A fresh scope each time: the navigator key is shared by every test.
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(tester, size: size, location: location);
}

/// Pumps [screen] alone (no Home underneath it), so a layout check sees only
/// this page. Home already overflows at text 1.3 on 428x926 (a separate
/// issue), which would otherwise fail these tests.
Future<void> _pumpAlone(
  WidgetTester tester,
  Widget screen, {
  required Size size,
  required double textScale,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('SettingsScreen (GAP-07): the placeholder page', () {
    testWidgets('shows the notice, the links and the version', (tester) async {
      await _open(tester);

      expect(find.text(SettingsScreen.title), findsOneWidget);
      expect(
        find.widgetWithText(AppAlert, "Settings aren't designed yet."),
        findsOneWidget,
      );
      expect(find.widgetWithText(AppListRow, 'Terms'), findsOneWidget);
      expect(find.widgetWithText(AppListRow, 'Privacy Policy'), findsOneWidget);
      expect(find.widgetWithText(AppListRow, 'Version'), findsOneWidget);
      expect(find.text('0.1 · sample data'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Terms opens its coming-soon route', (tester) async {
      await _open(tester);
      await tester.tap(find.widgetWithText(AppListRow, 'Terms'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.terms);
      expect(find.byType(ComingSoonScreen), findsOneWidget);
    });

    testWidgets('Privacy Policy opens its coming-soon route', (tester) async {
      await _open(tester);
      await tester.tap(find.widgetWithText(AppListRow, 'Privacy Policy'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.privacy);
      expect(find.byType(ComingSoonScreen), findsOneWidget);
    });

    testWidgets('the version row does not open anything', (tester) async {
      await _open(tester);
      await tester.tap(find.widgetWithText(AppListRow, 'Version'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.settings);
    });

    testWidgets('the back button pops to Home', (tester) async {
      await _open(tester);
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('a deep link goes back to Profile when nothing is under it', (
      tester,
    ) async {
      await _open(tester);
      // Without a route under it, the screen cannot pop: pop to the root
      // first by going to settings directly.
      router(tester).go(Routes.settings);
      await tester.pumpAndSettle();
      await tester.tap(_back);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.profile);
    });
  });

  group('SettingsScreen (GAP-07): layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            await _pumpAlone(
              tester,
              const SettingsScreen(),
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            expect(find.byType(AppAlert), findsOneWidget);
            final version = find.widgetWithText(AppListRow, 'Version');
            await tester.ensureVisible(version);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(
              tester.getRect(version).bottom,
              lessThanOrEqualTo(size.height),
            );
          },
        );
      }
    }
  });
}
