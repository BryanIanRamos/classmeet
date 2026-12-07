import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/quiz.dart';

/// One question on "Review questions" (v2 PP5): its format in a grey chip
/// ("Multiple choice"), the prompt, and where it comes from ("Source:
/// Week 1 · Computer Basics"; PP5 draws "Source: page 2", which the data
/// does not hold, INC-83).
///
/// Geometry (PP5): 1 Grey-300 border, radius 14 drawn (16 here, the nearest
/// token), 16 inside, 8 between the lines; the chip is Grey-50, radius 12,
/// 4/10 inside. PP5's off-scale type maps to the nearest styles: the chip
/// C2 semibold, the prompt B4, the source C1. The small Sage square PP5
/// draws at the chip's right is an unnamed placeholder, left out.
class GeneratedQuestionCard extends StatelessWidget {
  const GeneratedQuestionCard({super.key, required this.question});

  final Question question;

  /// Horizontal padding inside the chip (PP5 "4/10").
  static const _chipPadding = 10.0;

  /// "Source: Week 1 · Computer Basics", or null without a source.
  static String? sourceOf(Question question) => switch (question.sourceLabel) {
    final label? => 'Source: $label',
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final source = sourceOf(question);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceWhite,
        border: Border.all(color: AppColors.grey300),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: _chipPadding,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Text(
              question.type.label,
              style: AppTypography.c2.copyWith(
                color: AppColors.grey500,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            question.prompt,
            style: AppTypography.b4.copyWith(color: colors.textPrimary),
          ),
          if (source != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              source,
              style: AppTypography.c1.copyWith(color: AppColors.grey500),
            ),
          ],
        ],
      ),
    );
  }
}
