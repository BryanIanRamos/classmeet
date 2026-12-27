import 'package:flutter/material.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_illustration.dart';
import '../../../../core/widgets/layout/dim_in_dark.dart';
import '../../../../data/models/study_class.dart';

/// The class a code found, on "Is this your class?" (CF1): the owl on a
/// Talon-50 band over "ITE16 · Database Management Systems", the teacher and
/// school, and the term and class size.
///
/// The frame (lo-fi "LF" kit, INC-83) maps to the nearest tokens: a 1
/// Grey-300 outline at radius 16 (drawn 14), the band 80 tall with radius 12,
/// the text padded 16/14 with 4 between, the title S1 (drawn 17/700) and the
/// lines C1 Grey-500. A line whose parts are all missing is left out.
class JoinClassCard extends StatelessWidget {
  const JoinClassCard({super.key, required this.studyClass});

  final StudyClass studyClass;

  static const bandHeight = 80.0;

  /// The outline's width (Border.all's default).
  static const _borderWidth = 1.0;
  static const _textPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: 14,
  );

  /// "Prof. Dave Ramos · Caraga State University".
  static String teacherLineOf(StudyClass c) =>
      [c.teacher, ?c.school].join(' · ');

  /// "1st semester 2026–27 · 38 students", or null with neither.
  static String? termLineOf(StudyClass c) {
    final parts = [
      ?c.term,
      if (c.studentCount case final n?) n == 1 ? '1 student' : '$n students',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppSemanticColors.fixedLight;
    final caption = AppTypography.c1.copyWith(color: colors.textSecondary);
    final termLine = termLineOf(studyClass);
    return DimInDark(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300.fixedLight),
        ),
        child: Padding(
          padding: const EdgeInsets.all(_borderWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: bandHeight,
                decoration: BoxDecoration(
                  color: AppColors.talon50.fixedLight,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                alignment: Alignment.center,
                child: const AppIllustration(AppImages.homeJoinPreviewOwl),
              ),
              Padding(
                padding: _textPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${studyClass.code} · ${studyClass.title}',
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(teacherLineOf(studyClass), style: caption),
                    if (termLine != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(termLine, style: caption),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
