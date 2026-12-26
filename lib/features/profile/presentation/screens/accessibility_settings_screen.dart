import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../core/widgets/selection/selectable_card.dart';
import '../../../play/application/game_sounds.dart';
import '../../application/accessibility_controller.dart';
import '../widgets/settings_page.dart';

/// Settings → Accessibility (GAP-74, `/profile/settings/accessibility`, no
/// frame): the app's text size (Default, Large, Larger), reduced motion and
/// bold text, on top of the phone's own settings, and the games' sound
/// effects. They are kept on this device and show at once across the app.
///
/// PP4's line also names dark mode and a dyslexia-friendly font; the app has
/// neither yet (INC-117), so the line names what this page has.
class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});

  static const title = 'Accessibility';
  static const textSizeTitle = 'Text size';
  static const textSizeLine = "Adds to your phone's text size.";
  static const motionTitle = 'Reduce motion';
  static const motionLine = 'Fewer animations in games and between pages.';
  static const boldTitle = 'Bold text';
  static const boldLine = 'Thicker letters everywhere in the app.';

  static const soundTitle = 'Sound effects';
  static const soundLine = 'Sounds in games. Your own music keeps playing.';

  static Key sizeKeyOf(AppTextSize size) => ValueKey('text-size-$size');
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
    final sounds = ref.watch(gameSoundsOnProvider);
    final editor = ref.read(accessibilityProvider.notifier);
    return SettingsPage<AccessibilitySettings>(
      title: title,
      view: AsyncData(settings),
      onRetry: () {},
      content: (settings) => [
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
