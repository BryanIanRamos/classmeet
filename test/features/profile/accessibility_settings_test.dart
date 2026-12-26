import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/core/widgets/selection/selectable_card.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/profile/application/accessibility_controller.dart';
import 'package:classmeet/features/profile/presentation/screens/accessibility_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Settings → Accessibility (GAP-74): text size, reduced motion, bold text.

Future<MemoryDevicePrefs> _open(
  WidgetTester tester, {
  Map<String, Object> stored = const {},
  Size size = const Size(428, 926),
}) async {
  final prefs = MemoryDevicePrefs(stored);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    size: size,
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

Finder _toggleOf(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(AppToggle));

MediaQueryData _media(WidgetTester tester) =>
    MediaQuery.of(tester.element(find.byType(AccessibilitySettingsScreen)));

void main() {
  test('the default adds nothing to the phone', () {
    const media = MediaQueryData(textScaler: TextScaler.linear(1.2));
    expect(
      identical(const AccessibilitySettings().applyTo(media), media),
      isTrue,
    );
    final larger = const AccessibilitySettings(
      textSize: AppTextSize.larger,
      reduceMotion: true,
    ).applyTo(media);
    expect(larger.textScaler.scale(10), closeTo(10 * 1.2 * 1.3, 0.001));
    expect(larger.disableAnimations, isTrue);
    expect(larger.boldText, isFalse);
  });

  testWidgets('a larger size scales the app and is kept', (tester) async {
    final prefs = await _open(tester);
    expect(_media(tester).textScaler.scale(10), 10);
    final larger = find.byKey(
      AccessibilitySettingsScreen.sizeKeyOf(AppTextSize.larger),
    );
    await _tap(tester, larger);
    expect(tester.widget<SelectableCard>(larger).selected, isTrue);
    expect(_media(tester).textScaler.scale(10), closeTo(13, 0.001));
    expect(prefs.getString(PrefKeys.a11yTextSize), 'larger');
  });

  testWidgets('reduce motion and bold text apply and are kept', (tester) async {
    final prefs = await _open(tester);
    await _tap(tester, _toggleOf(AccessibilitySettingsScreen.motionKey));
    await _tap(tester, _toggleOf(AccessibilitySettingsScreen.boldKey));
    expect(_media(tester).disableAnimations, isTrue);
    expect(_media(tester).boldText, isTrue);
    expect(prefs.getBool(PrefKeys.a11yReduceMotion), isTrue);
    expect(prefs.getBool(PrefKeys.a11yBoldText), isTrue);
  });

  testWidgets('sound effects are on until turned off, and kept', (
    tester,
  ) async {
    final prefs = await _open(tester);
    final sound = _toggleOf(AccessibilitySettingsScreen.soundKey);
    expect(tester.widget<AppToggle>(sound).value, isTrue);
    await _tap(tester, sound);
    expect(tester.widget<AppToggle>(sound).value, isFalse);
    expect(prefs.getBool(PrefKeys.playSounds), isFalse);
  });

  testWidgets('stored choices are read at launch', (tester) async {
    await _open(
      tester,
      stored: {PrefKeys.a11yTextSize: 'large', PrefKeys.a11yReduceMotion: true},
    );
    final large = find.byKey(
      AccessibilitySettingsScreen.sizeKeyOf(AppTextSize.large),
    );
    expect(tester.widget<SelectableCard>(large).selected, isTrue);
    expect(_media(tester).textScaler.scale(10), closeTo(11.5, 0.001));
    expect(_media(tester).disableAnimations, isTrue);
  });

  testWidgets('fits 360 at the largest size with text ×1.3', (tester) async {
    setTextScale(tester, 1.3);
    await _open(
      tester,
      size: const Size(360, 640),
      stored: {PrefKeys.a11yTextSize: 'larger'},
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(AccessibilitySettingsScreen.soundKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
