import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_semantic_colors.dart';
import 'package:classmeet/core/widgets/selection/selectable_card.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/profile/application/theme_mode_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/accessibility_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show useSize;

/// Light and dark mode (D-53): the palette's two values, the choice on
/// Settings → Accessibility, following the phone, and art cards that stay
/// light.

Future<MemoryDevicePrefs> _open(
  WidgetTester tester, {
  Map<String, Object> stored = const {},
}) async {
  final prefs = MemoryDevicePrefs(stored);
  useSize(tester, const Size(428, 926));
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    location: Routes.settingsPage('accessibility'),
    overrides: [devicePrefsProvider.overrideWithValue(prefs)],
  );
  return prefs;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Color _page(WidgetTester tester) => Theme.of(
  tester.element(find.byType(AccessibilitySettingsScreen)),
).scaffoldBackgroundColor;

void main() {
  tearDown(() => AppBrightness.dark = false);

  group('the palette', () {
    test('a colour reads its light value, or its dark one in dark mode', () {
      expect(AppColors.white.toARGB32(), 0xFFFFFFFF);
      expect(AppColors.grey900.toARGB32(), 0xFF131927);
      AppBrightness.dark = true;
      expect(AppColors.white.toARGB32(), 0xFF141A24);
      expect(AppColors.grey900.toARGB32(), 0xFFEEF0F4);
      expect(AppColors.white.fixedLight.toARGB32(), 0xFFFFFFFF);
      expect(AppColors.onFill.toARGB32(), 0xFFFFFFFF, reason: 'on a fill');
    });

    test('text roles stay readable on dark pages', () {
      AppBrightness.dark = true;
      const roles = AppSemanticColors.light;
      double contrast(Color a, Color b) {
        final (la, lb) = (a.computeLuminance(), b.computeLuminance());
        final (hi, lo) = la > lb ? (la, lb) : (lb, la);
        return (hi + 0.05) / (lo + 0.05);
      }

      for (final text in [
        roles.textPrimary,
        roles.textSecondary,
        roles.textAccent,
        roles.textLinks,
      ]) {
        expect(
          contrast(text, roles.surfaceWhite),
          greaterThan(4.5),
          reason: '$text',
        );
      }
      expect(roles.textPrimaryWhite.toARGB32(), 0xFFFFFFFF);
      expect(
        AppSemanticColors.fixedLight.textPrimary.toARGB32(),
        0xFF131927,
        reason: 'art cards keep dark copy',
      );
    });
  });

  testWidgets('the theme follows the phone by default', (tester) async {
    await _open(tester);
    final card = find.byKey(
      AccessibilitySettingsScreen.themeKeyOf(AppThemeChoice.system),
    );
    expect(tester.widget<SelectableCard>(card).selected, isTrue);
    expect(AppBrightness.dark, isFalse);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    expect(AppBrightness.dark, isTrue);
    expect(find.byType(AccessibilitySettingsScreen), findsOneWidget);
    expect(_page(tester).toARGB32(), 0xFF141A24);
  });

  testWidgets('Dark turns the app dark at once and is kept; Light turns it '
      'back', (tester) async {
    final prefs = await _open(tester);
    expect(_page(tester).toARGB32(), 0xFFFFFFFF);
    await _tap(
      tester,
      find.byKey(AccessibilitySettingsScreen.themeKeyOf(AppThemeChoice.dark)),
    );
    expect(AppBrightness.dark, isTrue);
    expect(prefs.getString(PrefKeys.appearanceTheme), 'dark');
    expect(
      find.byType(AccessibilitySettingsScreen),
      findsOneWidget,
      reason: 'the page stays open',
    );
    expect(_page(tester).toARGB32(), 0xFF141A24);
    expect(tester.takeException(), isNull);

    await _tap(
      tester,
      find.byKey(AccessibilitySettingsScreen.themeKeyOf(AppThemeChoice.light)),
    );
    expect(AppBrightness.dark, isFalse);
    expect(_page(tester).toARGB32(), 0xFFFFFFFF);
  });

  testWidgets('a page on a tab is drawn again in the new mode, both ways', (
    tester,
  ) async {
    useSize(tester, const Size(428, 926));
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHome(
      tester,
      overrides: [devicePrefsProvider.overrideWithValue(MemoryDevicePrefs())],
    );
    final greeting = find.textContaining('Good evening');
    expect(greeting, findsOneWidget);
    final light = tester.renderObject(greeting);

    final theme = container(tester).read(themeChoiceProvider.notifier);
    await theme.set(AppThemeChoice.dark);
    await tester.pumpAndSettle();
    expect(AppBrightness.dark, isTrue);
    final dark = tester.renderObject(greeting);
    // A new render object paints the new mode; one moved over from the old
    // tree keeps the old mode's colours.
    expect(identical(dark, light), isFalse);

    await theme.set(AppThemeChoice.light);
    await tester.pumpAndSettle();
    expect(AppBrightness.dark, isFalse);
    expect(identical(tester.renderObject(greeting), dark), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved Dark opens dark', (tester) async {
    await _open(tester, stored: {PrefKeys.appearanceTheme: 'dark'});
    expect(AppBrightness.dark, isTrue);
  });

  test('the choice decides, or the phone when it follows the phone', () {
    final container = ProviderContainer(
      overrides: [
        devicePrefsProvider.overrideWithValue(
          MemoryDevicePrefs({PrefKeys.appearanceTheme: 'light'}),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(themeChoiceProvider), AppThemeChoice.light);
    expect(container.read(darkModeProvider), isFalse);
  });
}
