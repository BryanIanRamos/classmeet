import 'package:flutter/material.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../data/models/classroom.dart';

/// The quiz due tonight, at the top of a class's stream (CF2): "Due tonight
/// · 11:59 PM" with "5 items" on the right, the quiz's title, and "Start
/// quiz".
///
/// A Grey-50 card with a 1 Grey-300 outline, radius 16, padded 14, 8
/// between the lines; the lines C1 semibold Grey-500 (drawn 12 and 11/600),
/// "5 items" in a Grey-50 chip (radius 12, padded 4/10, 12 from the due
/// line), the title S2 (drawn 15/700), the button Large (drawn 50).
class ClassDueCard extends StatelessWidget {
  const ClassDueCard({super.key, required this.quiz, required this.onStart});

  final ClassQuiz quiz;
  final VoidCallback? onStart;

  static const startLabel = 'Start quiz';
  static const _padding = 14.0;
  static const _chipPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: AppSpacing.xxs,
  );

  /// "Due tonight · 11:59 PM".
  static String dueLineOf(ClassQuiz quiz) =>
      'Due tonight · ${clockTime(quiz.dueAt!)}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final meta = AppTypography.c1.copyWith(
      color: colors.textSecondary,
      fontWeight: FontWeight.w600,
    );
    final items = quiz.itemCount;
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(dueLineOf(quiz), style: meta)),
              if (items != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: _chipPadding,
                  decoration: BoxDecoration(
                    color: AppColors.grey50,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Text(countNoun(items, 'item'), style: meta),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            quiz.title,
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton(label: startLabel, expand: true, onPressed: onStart),
        ],
      ),
    );
  }
}
