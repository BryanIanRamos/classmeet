import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../core/widgets/selection/selectable_card.dart';
import '../../../play/application/game_sounds.dart';
import '../../application/accessibility_controller.dart';
import '../../application/theme_mode_controller.dart';
import '../widgets/settings_page.dart';

/// Settings → Accessibility (GAP-74, `/profile/settings/accessibility`, no
/// frame): the theme (same as the phone, light or dark, D-53), the app's
/// text size (Default, Large, Larger), reduced motion and bold text, on top
/// of the phone's own settings, and the games' sound effects. They are kept
/// on this device and show at once across the app.
///
/// PP4's line also names a dyslexia-friendly font; the app has none yet
/// (INC-117).
class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});

  static const title = 'Accessibility';
  static const themeTitle = 'Theme';
  static const themeLine = 'Light or dark pages. Game scenes keep their art.';
  static const textSizeTitle = 'Text size';
  static const textSizeLine = "Adds to your phone's text size.";
  static const motionTitle = 'Reduce motion';
  static const motionLine = 'Fewer animations in games and between pages.';
  static const boldTitle = 'Bold text';
  static const boldLine = 'Thicker letters everywhere in the app.';

  static const soundTitle = 'Sound effects';
  static const soundLine = 'Sounds in games. Your own music keeps playing.';

  static Key sizeKeyOf(AppTextSize size) => ValueKey('text-size-$size');
  static Key themeKeyOf(AppThemeChoice choice) =>
      ValueKey('theme-${choice.name}');

  /// What a theme's card says.
  static String themeSampleOf(AppThemeChoice choice) => switch (choice) {
    AppThemeChoice.system => 'Light or dark, as your phone is set',
    AppThemeChoice.light => 'Light pages, day and night',
    AppThemeChoice.dark => 'Dark pages, easier on the eyes at night',
  };
  static const motionKey = Key('a11y-motion');
  static const boldKey = Key('a11y-bold');
  static const soundKey = Key('a11y-sound');

  /// What a size's card says, at that size.
  static String sampleOf(AppTextSize size) => switch (size) {
    AppTextSize.standard => 'The size your phone uses',
    AppTextSize.large => 'A little bigger',
    AppTextSize.larger => 'Bigger still',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(accessibilityProvider);
    final theme = ref.watch(themeChoiceProvider);
    final sounds = ref.watch(gameSoundsOnProvider);
    final editor = ref.read(accessibilityProvider.notifier);
    return SettingsPage<AccessibilitySettings>(
      title: title,
      view: AsyncData(settings),
      onRetry: () {},
      content: (settings) => [
        const SettingsGroupTitle(title: themeTitle, line: themeLine),
        for (final choice in AppThemeChoice.values) ...[
          SelectableCard(
            key: themeKeyOf(choice),
            title: choice.label,
            description: themeSampleOf(choice),
            selected: theme == choice,
            indicator: SelectableCardIndicator.radio,
            onTap: () => ref.read(themeChoiceProvider.notifier).set(choice),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.md),
        const SettingsGroupTitle(title: textSizeTitle, line: textSizeLine),
        for (final size in AppTextSize.values) ...[
          SelectableCard(
            key: sizeKeyOf(size),
            title: size.label,
            description: sampleOf(size),
            selected: settings.textSize == size,
            indicator: SelectableCardIndicator.radio,
            onTap: () => editor.setTextSize(size),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.md),
        AppToggleRow(
          key: motionKey,
          title: motionTitle,
          caption: motionLine,
          value: settings.reduceMotion,
          onChanged: (on) => editor.setReduceMotion(on: on),
        ),
        const SizedBox(height: AppSpacing.md),
        AppToggleRow(
          key: boldKey,
          title: boldTitle,
          caption: boldLine,
          value: settings.boldText,
          onChanged: (on) => editor.setBoldText(on: on),
        ),
        const SizedBox(height: AppSpacing.md),
        AppToggleRow(
          key: soundKey,
          title: soundTitle,
          caption: soundLine,
          value: sounds,
          onChanged: (on) =>
              ref.read(gameSoundsOnProvider.notifier).set(on: on),
        ),
      ],
    );
  }
}
