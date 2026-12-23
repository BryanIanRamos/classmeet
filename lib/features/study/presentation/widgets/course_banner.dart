import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/study_class.dart';

/// The banner under the back bar of the course overview (frame 85, "Frame
/// 1149"): a library icon on a Sage-100 tile, "COURSE OVERVIEW", the course
/// title and the teacher.
///
/// A plain Sage-50 card, radius 16, padding 16 and no outline: the design has
/// no art in it, so nothing waits on the manual exports (1.8). The title takes
/// up to two lines, so a long course name stays readable; the design's is one.
class CourseBanner extends StatelessWidget {
  const CourseBanner({super.key, required this.course});

  final StudyClass course;

  /// Side of the icon tile (Figma "Button" 40x40) and its glyph.
  static const tileSize = 40.0;
  static const iconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      color: AppColors.sage50,
      borderColor: null,
      child: Row(
        children: [
          Container(
            width: tileSize,
            height: tileSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.xs)),
            ),
            child: const Icon(
              AppIcons.libraryBig,
              size: iconSize,
              color: AppColors.sage500,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COURSE OVERVIEW',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.c1.copyWith(
                    color: colors.textSecondaryAccent,
                  ),
                ),
                Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.s1.copyWith(color: colors.textPrimary),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: Text(
                    course.teacher,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
