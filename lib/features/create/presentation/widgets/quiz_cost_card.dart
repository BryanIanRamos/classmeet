import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// "Estimated cost" under the sources (frame 114, "Frame 1173"): the talon
/// cost on the right and "Available credits: 24 Talons" below, on Sage-50
/// (radius 16, padding 16).
class QuizEstimatedCostCard extends StatelessWidget {
  const QuizEstimatedCostCard({
    super.key,
    required this.cost,
    required this.available,
  });

  final int cost;

  /// The talon balance; null hides its line (the wallet is loading or failed).
  final int? available;

  static const title = 'Estimated cost';

  /// Height of the first line (the badge beside it is 24).
  static const _lineHeight = 24.0;

  /// The coins icon and its gap to the number (the spec pads the number with
  /// three spaces).
  static const _iconSize = 16.0;
  static const _iconGap = 6.0;

  /// "Available credits: 24 Talons".
  static String availableLabel(int talons) =>
      'Available credits: ${countNoun(talons, 'Talon')}';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _lineHeight),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.c1.copyWith(color: AppColors.sage900),
                  ),
                ),
                Semantics(
                  label: countNoun(cost, 'talon'),
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.coins,
                          size: _iconSize,
                          color: AppColors.talon500,
                        ),
                        const SizedBox(width: _iconGap),
                        Text(
                          '$cost',
                          style: AppTypography.buttonTiny.copyWith(
                            color: AppColors.talon500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (available case final talons?)
            Text(
              availableLabel(talons),
              style: AppTypography.c3.copyWith(color: AppColors.sage500),
            ),
        ],
      ),
    );
  }
}

/// "Total cost" above the preview's buttons (frame 116, "Frame 1173"): "2
/// Talon credits" on the right, on Talon-100 (radius 16, padding 16).
class QuizTotalCostCard extends StatelessWidget {
  const QuizTotalCostCard({super.key, required this.cost});

  final int cost;

  static const title = 'Total cost';

  /// Gap between the two texts (spec gap 8).
  static const _gap = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.talon100,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.c2.copyWith(color: AppColors.talon900),
            ),
          ),
          const SizedBox(width: _gap),
          Text(
            countNoun(cost, 'Talon credit'),
            style: AppTypography.c2.copyWith(color: AppColors.talon700),
          ),
        ],
      ),
    );
  }
}
