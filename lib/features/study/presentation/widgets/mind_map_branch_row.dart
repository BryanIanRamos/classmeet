import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// One branch of the mind map view (spec CS9 "Details" rows, 380×59): the
/// branch's [title] (S2) over its [caption] (C1 grey), on Grey-50 with a 1
/// Grey-300 border inside the box, r16.
///
/// The look of `AppInfoRow`, but tighter: 7 above and below instead of 12
/// (only CS9 draws rows this compact, so it stays a feature widget).
class MindMapBranchRow extends StatelessWidget {
  const MindMapBranchRow({super.key, required this.title, this.caption});

  final String title;
  final String? caption;

  /// Padding inside the 1 border: 7 above and below, 14 at the sides.
  static const padding = EdgeInsets.symmetric(vertical: 7, horizontal: 14);

  /// Gap between the title and the caption.
  static const lineGap = 3.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = this.caption;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.grey50,
        border: Border.all(color: AppColors.grey300),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          if (caption != null) ...[
            const SizedBox(height: lineGap),
            Text(
              caption,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
