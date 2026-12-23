import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/review_center.dart';

/// The top of a review center (CF7): the Sage-100 band, the center's circle,
/// name, "Organization · Batch 2027 · May board exam" and "Verified", then
/// three tiles: days to the board exam, mock exams taken, readiness.
///
/// Lo-fi (INC-106): the band is the kit's image placeholder (80 tall, radius
/// 12) with the graduation cap standing in for the art, as on the class page;
/// the 44 circle carries a school glyph. Drawn 17/700 and 12, the name is S1
/// and the line C1 Grey-500; "Verified" is a Grey-50 pill (radius 12, padded
/// 4/10) in C1 semibold Grey-500. The tiles are Grey-50, radius 16 (drawn
/// 14), padded 12, 10 apart: the value S1 (drawn 18/700) over the label C1
/// Grey-500. 12 between the parts.
class ReviewCenterHeader extends StatelessWidget {
  const ReviewCenterHeader({
    super.key,
    required this.center,
    required this.now,
  });

  final ReviewCenter center;

  /// Today, for the days to the board exam.
  final DateTime now;

  static const verifiedLabel = 'Verified';
  static const bandHeight = 80.0;
  static const avatarSize = 44.0;
  static const _glyphSize = 28.0;
  static const _avatarGlyphSize = 22.0;
  static const _avatarGap = 10.0;
  static const _tileGap = 10.0;
  static const _lineGap = 2.0;
  static const _pillPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: AppSpacing.xxs,
  );

  /// "Organization · Batch 2027 · May board exam".
  static String metaOf(ReviewCenter c) => '${c.kind} · ${c.batch} · ${c.exam}';

  /// The three tiles: value and label ("214", "Days to board").
  static List<(String, String)> statsOf(ReviewCenter c, DateTime now) {
    final days = daysUntil(c.boardExamOn, now);
    return [
      ('${days < 0 ? 0 : days}', 'Days to board'),
      ('${c.mockExamsTaken} of ${c.mockExamsTotal}', 'Mock exams'),
      ('${(c.readiness * 100).round()}%', 'Readiness'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final secondary = AppTypography.c1.copyWith(color: colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: bandHeight,
          decoration: BoxDecoration(
            color: AppColors.sage100,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          alignment: Alignment.center,
          child: Icon(
            AppIcons.graduationCap,
            size: _glyphSize,
            color: colors.iconSecondaryAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Container(
              width: avatarSize,
              height: avatarSize,
              decoration: const BoxDecoration(
                color: AppColors.sage100,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                AppIcons.school,
                size: _avatarGlyphSize,
                color: colors.iconAccent,
              ),
            ),
            const SizedBox(width: _avatarGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    center.name,
                    style: AppTypography.s1.copyWith(color: colors.textPrimary),
                  ),
                  Text(metaOf(center), style: secondary),
                ],
              ),
            ),
            if (center.verified) ...[
              const SizedBox(width: _avatarGap),
              Container(
                padding: _pillPadding,
                decoration: BoxDecoration(
                  color: AppColors.grey50,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Text(
                  verifiedLabel,
                  style: secondary.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (value, label)) in statsOf(
                center,
                now,
              ).indexed) ...[
                if (i > 0) const SizedBox(width: _tileGap),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          value,
                          style: AppTypography.s1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: _lineGap),
                        Text(label, style: secondary),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
