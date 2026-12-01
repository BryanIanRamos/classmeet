import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// A small label pill of the quiz screens (frames 123, 124 and 125): C3 text
/// with 4 above and below and 8 at the sides, radius 12, and an optional 16
/// icon 10 before it. Sage by default ("Multiple choice"); the game mode of
/// 124 is grey and the points of 125 are Sprout.
class QuizPill extends StatelessWidget {
  const QuizPill({
    super.key,
    required this.label,
    this.icon,
    this.color = AppColors.sage100,
    this.textColor = AppColors.sage500,
    this.iconColor = AppColors.sage500,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final Color iconColor;

  static const radius = 12.0;
  static const iconSize = 16.0;

  /// Gap between the icon and the label (spec 124: gap 10).
  static const iconGap = 10.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(radius)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, size: iconSize, color: iconColor),
            const SizedBox(width: iconGap),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c3.copyWith(color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}
