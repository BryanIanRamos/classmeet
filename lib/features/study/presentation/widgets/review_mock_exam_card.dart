import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../data/models/review_center.dart';

/// The next mock exam of a review center (CF7): "Next: Mock board exam 2",
/// "Sat, Oct 18 · 8:00 AM · On-site or in the app · 100 items", then "Set
/// reminder" and "View coverage".
///
/// "Set reminder" turns into an outline "Reminder set" with a check; a tap
/// there turns the reminder off (INC-106). Both buttons are small (32, drawn
/// 29–31), 8 apart; the outlines are the neutral tone of the other class
/// screens (drawn Grey-300 with a Grey-900 label). [onReminder] null greys
/// the reminder button while a change is on its way.
///
/// A Grey-50 card with a 1 Grey-300 border, radius 16, padded 14, 8 between
/// lines. Drawn 15/700 and 12, the title is B3 bold and the line C1 Grey-500.
class ReviewMockExamCard extends StatelessWidget {
  const ReviewMockExamCard({
    super.key,
    required this.exam,
    required this.reminderSet,
    required this.onReminder,
    required this.onViewCoverage,
  });

  final ReviewMockExam exam;
  final bool reminderSet;
  final VoidCallback? onReminder;
  final VoidCallback onViewCoverage;

  static const setReminderLabel = 'Set reminder';
  static const reminderSetLabel = 'Reminder set';
  static const viewCoverageLabel = 'View coverage';
  static const _padding = 14.0;

  static const reminderKey = ValueKey('review-mock-exam-reminder');

  /// "Next: Mock board exam 2".
  static String titleOf(ReviewMockExam e) => 'Next: ${e.title}';

  /// "Sat, Oct 18 · 8:00 AM · On-site or in the app · 100 items".
  static String metaOf(ReviewMockExam e) => [
    weekdayMonthDay(e.startsAt),
    clockTime(e.startsAt),
    e.venue,
    '${e.itemCount} items',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titleOf(exam),
            style: AppTypography.b3Bold.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            metaOf(exam),
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (reminderSet)
                AppButton(
                  key: reminderKey,
                  label: reminderSetLabel,
                  size: AppButtonSize.small,
                  style: AppButtonStyle.outline,
                  tone: AppButtonTone.neutral,
                  leadingIcon: AppIcons.check,
                  onPressed: onReminder,
                )
              else
                AppButton(
                  key: reminderKey,
                  label: setReminderLabel,
                  size: AppButtonSize.small,
                  onPressed: onReminder,
                ),
              AppButton(
                label: viewCoverageLabel,
                size: AppButtonSize.small,
                style: AppButtonStyle.outline,
                tone: AppButtonTone.neutral,
                onPressed: onViewCoverage,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
