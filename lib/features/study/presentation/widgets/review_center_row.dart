import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/review_center.dart';
import 'classes_row.dart';

/// A review center on My Classes (93, under "Review centers"; INC-50): the
/// class rows' card with a school glyph on a Sage tile, the name, "Organization
/// · Batch 2027 · May board exam" and "214 days to the board exam", then a
/// chevron. It opens the review center (CF7).
///
/// The design has no entry to CF7 (INC-50); this row reuses [ClassesRow]'s
/// measurements so the two lists read as one page.
class ReviewCenterRow extends StatelessWidget {
  const ReviewCenterRow({
    super.key,
    required this.center,
    required this.now,
    required this.onTap,
  });

  final ReviewCenter center;

  /// Today, for the days to the board exam.
  final DateTime now;
  final VoidCallback onTap;

  /// "214 days to the board exam", "Board exam today".
  static String countdownOf(ReviewCenter c, DateTime now) {
    final days = daysUntil(c.boardExamOn, now);
    if (days <= 0) return 'Board exam today';
    return '${countNoun(days, 'day')} to the board exam';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: ClassesRow.slot,
                  height: ClassesRow.slot,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.sage100,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadii.xs),
                    ),
                  ),
                  child: const Icon(
                    AppIcons.school,
                    size: ClassesRow.iconSize,
                    color: AppColors.sage500,
                  ),
                ),
                const SizedBox(width: ClassesRow.tileGap),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        center.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.s1.copyWith(
                          color: AppColors.grey900,
                        ),
                      ),
                      const SizedBox(height: ClassesRow.lineGap),
                      Text(
                        '${center.kind} · ${center.batch} · ${center.exam}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: ClassesRow.lineGap),
                      Text(
                        countdownOf(center, now),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c3.copyWith(
                          color: colors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ClassesRow.chevronGap),
          SizedBox.square(
            dimension: ClassesRow.slot,
            child: Center(
              child: Icon(
                AppIcons.chevronRight,
                size: ClassesRow.iconSize,
                color: colors.iconGrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
