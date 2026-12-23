import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// The info note at the foot of Downloads (frame 90, "Frame 1173"): a Sky-50
/// card (radius 16, padding 16, no border) with a 16 info icon, 16 before the
/// text (C3, Sky-700), both at the top of the row. The text takes as many
/// lines as it needs (two at 428).
class DownloadsNote extends StatelessWidget {
  const DownloadsNote({super.key});

  /// The design's text ("AI explanations and score syncing may require an
  /// internet connection"; the frame has a double space after "and").
  static const text =
      'Downloaded reviewers can be read offline. AI explanations and score '
      'syncing may require an internet connection.';

  /// Size of the icon (spec 90).
  static const iconSize = 16.0;

  /// Gap between the icon and the text (spec 90: gap 16).
  static const iconGap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.sky50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.info, size: iconSize, color: AppColors.sky700),
            const SizedBox(width: iconGap),
            Expanded(
              child: Text(
                text,
                style: AppTypography.c3.copyWith(color: AppColors.sky700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
