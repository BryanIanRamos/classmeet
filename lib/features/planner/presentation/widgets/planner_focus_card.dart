import 'package:flutter/material.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/planner.dart';

/// AP6's exam card (an [AppCard]: Grey-50, Grey-300 border, radius 16,
/// padding 16): the title and "in 9 days", the readiness bar, and "72%
/// ready · 4 topics left to review". Tapping it opens the exam's plan (AP8).
///
/// Grey-50 fill, Grey-300 border, radius 16, padding 16, 10 apart, as drawn;
/// title S2 (drawn 16/700), "in 9 days" B4 (13/600), the line B3 (13/400);
/// the bar the DS progress bar (a Grey-200 track: the lo-fi draws Grey-50 on
/// Grey-50).
class PlannerFocusCard extends StatelessWidget {
  const PlannerFocusCard({
    super.key,
    required this.exam,
    required this.now,
    this.onTap,
  });

  static const _gap = 10.0;

  final PlannedExam exam;
  final DateTime now;
  final VoidCallback? onTap;

  /// "62%".
  static String percentOf(double value) => '${(value * 100).round()}%';

  /// "62% ready · 3 topics left to review", or "90% ready · on track".
  static String readinessLineOf(PlannedExam exam) {
    final left = exam.topicsToReview.length;
    return [
      '${percentOf(exam.readiness)} ready',
      if (left > 0)
        '${countNoun(left, 'topic')} left to review'
      else
        'on track',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      semanticLabel: exam.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exam.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                inDaysOf(exam.dueAt, now),
                style: AppTypography.b4.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: _gap),
          AppProgressBar(value: exam.readiness),
          const SizedBox(height: _gap),
          Text(
            readinessLineOf(exam),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
