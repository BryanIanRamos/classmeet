import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';

/// The "Streak freeze" card of SS1: a 44 Sage-100 tile (radius 12) with a
/// Plume snowflake, beside "1 streak freeze left" (S2) over what a freeze
/// does (B3 Grey-500). Grey-50 with a Grey-300 border, radius 16, 15 inside,
/// 12 between the tile and the text.
class StreakFreezeCard extends StatelessWidget {
  const StreakFreezeCard({super.key, required this.freezesLeft});

  final int freezesLeft;

  static const body =
      'A freeze can protect your streak if you miss a study day.';

  /// Inner padding (spec "Streak freeze": 15).
  static const padding = 15.0;
  static const tileSize = 44.0;
  static const iconSize = 22.0;

  /// Space between the two lines (spec: 3).
  static const lineGap = 3.0;

  /// "1 streak freeze left", "2 streak freezes left" or, with none, "No
  /// streak freezes left" (provisional, GAP-50).
  static String titleOf(int freezesLeft) => switch (freezesLeft) {
    <= 0 => 'No streak freezes left',
    1 => '1 streak freeze left',
    _ => '$freezesLeft streak freezes left',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(padding),
      child: Row(
        children: [
          Container(
            width: tileSize,
            height: tileSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.sm)),
            ),
            child: const Icon(
              AppIcons.snowflake,
              size: iconSize,
              color: AppColors.plume500,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleOf(freezesLeft),
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: lineGap),
                Text(
                  body,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
