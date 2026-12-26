import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/selection/app_radio.dart';
import '../../../../data/models/quiz.dart';

/// The icon of a game mode: book-open, flame, swords and gamepad-2 (122,
/// 123, 124), zap for Boss Fight (D-31), dices for Semester Rush (D-34) and
/// a snowy mountain for Summit Climb (D-49).
IconData gameModeIcon(GameMode mode) => switch (mode) {
  GameMode.standard => AppIcons.bookOpen,
  GameMode.streakRun => AppIcons.flame,
  GameMode.reviewerQuest => AppIcons.swords,
  GameMode.quizBattle => AppIcons.gamepad2,
  GameMode.bossFight => AppIcons.zap,
  GameMode.semesterRush => AppIcons.dices,
  GameMode.summitClimb => AppIcons.mountainSnow,
};

/// A game mode on the quiz setup (frame 123, "Frame 28"): its icon (24,
/// Sage-500), name (Inter B1) and caption (C1 Grey-500), and a radio at the
/// end, on Grey-50 (radius 16, padding 12). The chosen one is Sage-50 with a
/// 1 Sage-500 outline and a Sage-500 name.
///
/// Figma lays the outline out, so its chosen row is 66 tall and the others
/// 64; here every row keeps the outline's space (in its own fill), so
/// choosing never moves the list (as INC-15). The caption wraps.
class QuizModeRow extends StatelessWidget {
  const QuizModeRow({
    super.key,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final GameMode mode;
  final bool selected;
  final VoidCallback onTap;

  static const iconSize = 24.0;
  static const borderWidth = 1.0;

  /// Gap between the icon and the text, and between the text and the radio.
  static const _iconGap = AppSpacing.sm;
  static const _radioGap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = selected ? AppColors.sage50 : AppColors.grey50;
    return Semantics(
      button: true,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      label: '${mode.label}, ${mode.longCaption}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
            border: Border.all(color: selected ? AppColors.sage500 : fill),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm + borderWidth),
            child: Row(
              children: [
                Icon(
                  gameModeIcon(mode),
                  size: iconSize,
                  color: colors.iconSecondaryAccent,
                ),
                const SizedBox(width: _iconGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode.label,
                        style: AppTypography.interB1.copyWith(
                          color: selected
                              ? colors.textSecondaryAccent
                              : colors.textPrimary,
                        ),
                      ),
                      Text(
                        mode.longCaption,
                        style: AppTypography.c1.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: _radioGap),
                // Drawn only: the row takes the taps.
                IgnorePointer(
                  child: ExcludeFocus(
                    child: AppRadio<bool>(
                      value: true,
                      groupValue: selected,
                      onChanged: (_) {},
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
