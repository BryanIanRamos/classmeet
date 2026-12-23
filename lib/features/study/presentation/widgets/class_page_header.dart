import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/study_class.dart';

/// The top of a class page (CF2–CF6): a Sage-100 band, then "ITE13 ·
/// Introduction to Computing" over "Prof. Rhea Santos · BSIT 2A".
///
/// The band is the lo-fi kit's image placeholder (80 tall, radius 12, a 28
/// image glyph); the class glyph stands in for the missing art (INC-86). The
/// title is S1 (drawn 18/700), the line C1 Grey-500, 2 apart, 12 under the
/// band.
class ClassPageHeader extends StatelessWidget {
  const ClassPageHeader({super.key, required this.studyClass});

  final StudyClass studyClass;

  static const bandHeight = 80.0;
  static const glyphSize = 28.0;
  static const _titleGap = 2.0;

  /// "Prof. Rhea Santos · BSIT 2A", or the teacher alone.
  static String subtitleOf(StudyClass c) => [c.teacher, ?c.section].join(' · ');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
            size: glyphSize,
            color: colors.iconSecondaryAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${studyClass.code} · ${studyClass.title}',
          style: AppTypography.s1.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: _titleGap),
        Text(
          subtitleOf(studyClass),
          style: AppTypography.c1.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
