import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/selection/app_checkbox.dart';
import '../../../../data/models/planner.dart';

/// One deadline on AP12, outlined Grey-300 with radius 12: a task with its
/// checkbox ("ITE 13 Lab report" / "Due Fri, Oct 10 · 11:59 PM"; the whole
/// row ticks it), or an exam with its readiness ("DS Midterm" / "Tue, Oct
/// 14 · 62% ready") and a "Review" badge (the row opens its plan, AP8).
///
/// The frame draws the exam's lead square filled like a ticked box; an exam
/// is not ticked off, so it shows a Sage-500 tile with a white notebook
/// glyph instead (INC-93). Title B4 semibold (drawn 14/600), line C1, the
/// badge a tiny neutral soft one (Grey-200 for the drawn Grey-50).
class DeadlineRow extends StatelessWidget {
  /// A task deadline; [onChanged] gets the new done state.
  const DeadlineRow.task({
    super.key,
    required PlannedTask this.task,
    required ValueChanged<bool> this.onChanged,
  }) : exam = null,
       onTap = null;

  /// An exam; [onTap] opens its plan.
  const DeadlineRow.exam({
    super.key,
    required PlannedExam this.exam,
    required VoidCallback this.onTap,
  }) : task = null,
       onChanged = null;

  static const reviewLabel = 'Review';

  /// The exam's lead tile, as the drawn 22 square.
  static const leadSize = 22.0;
  static const leadIconSize = 14.0;
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.sm,
    vertical: 10,
  );

  final PlannedTask? task;
  final PlannedExam? exam;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onTap;

  /// "Due Fri, Oct 10 · 11:59 PM", or "Due Sat, Oct 11" all day.
  static String taskLineOf(PlannedTask task) => task.allDay
      ? 'Due ${weekdayMonthDay(task.dueAt)}'
      : 'Due ${weekdayMonthDay(task.dueAt)} · ${clockTime(task.dueAt)}';

  /// "Tue, Oct 14 · 62% ready".
  static String examLineOf(PlannedExam exam) =>
      '${weekdayMonthDay(exam.dueAt)} · ${(exam.readiness * 100).round()}% '
      'ready';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final task = this.task;
    final exam = this.exam;
    final title = task?.title ?? exam!.title;
    final line = task != null ? taskLineOf(task) : examLineOf(exam!);

    final Widget lead;
    final VoidCallback rowTap;
    if (task != null) {
      lead = ExcludeSemantics(
        child: AppCheckbox(
          value: task.done,
          size: AppCheckboxSize.small,
          onChanged: onChanged,
        ),
      );
      rowTap = () => onChanged!(!task.done);
    } else {
      lead = Container(
        width: leadSize,
        height: leadSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.sage500,
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        child: Icon(
          AppIcons.notebookPen,
          size: leadIconSize,
          color: colors.textPrimaryWhite,
        ),
      );
      rowTap = onTap!;
    }

    return Semantics(
      button: task == null,
      checked: task?.done,
      label: '$title, $line',
      excludeSemantics: true,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.grey300),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: rowTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.grey50,
          child: Padding(
            padding: _padding,
            child: Row(
              children: [
                SizedBox(
                  width: leadSize,
                  child: Center(child: lead),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.b4.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        line,
                        style: AppTypography.c1.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (exam != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const AppBadge(
                    label: reviewLabel,
                    tone: AppBadgeTone.neutral,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
