import 'package:flutter/material.dart';

import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/planner.dart';

/// AP6's week strip: seven day cells, Monday to Sunday, 6 apart. A cell
/// shows the weekday, the date and a dot when the day has study tasks:
/// Sage-500 up to [today], Sage-100 after it (planned), white on the
/// [selected] cell, which fills Sage-500. Tapping a cell selects its day.
///
/// The lo-fi kit maps to tokens (INC-90): weekday C2 (drawn 11/500), date
/// S2 (16/700); cells 64 tall, radius 12, as drawn.
class PlannerWeekStrip extends StatelessWidget {
  const PlannerWeekStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  static const cellHeight = 64.0;
  static const dotSize = 6.0;
  static const _gap = 6.0;
  static const _textGap = 2.0;

  final List<PlanDay> days;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelected;

  static Key keyOf(DateTime day) =>
      ValueKey('planner-day-${day.year}-${day.month}-${day.day}');

  static Key dotKeyOf(DateTime day) =>
      ValueKey('planner-dot-${day.year}-${day.month}-${day.day}');

  /// The dot colour of [day], or null without tasks.
  static Color? dotColorOf(
    PlanDay day, {
    required bool selected,
    required DateTime today,
  }) {
    if (day.tasks.isEmpty) return null;
    if (selected) return AppColors.onFill;
    return day.date.isAfter(today) ? AppColors.sage100 : AppColors.sage500;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, day) in days.indexed) ...[
          if (i > 0) const SizedBox(width: _gap),
          Expanded(child: _cell(context, day)),
        ],
      ],
    );
  }

  Widget _cell(BuildContext context, PlanDay day) {
    final colors = context.colors;
    final isSelected = sameDay(day.date, selected);
    final dot = dotColorOf(day, selected: isSelected, today: today);
    final textColor = isSelected ? AppColors.onFill : colors.textPrimary;
    return Semantics(
      button: true,
      selected: isSelected,
      label: weekdayMonthDay(day.date),
      excludeSemantics: true,
      child: Material(
        key: keyOf(day.date),
        color: isSelected ? AppColors.sage500 : AppColors.grey50,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelected(day.date),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: SizedBox(
            height: cellHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    weekdayShort(day.date),
                    maxLines: 1,
                    style: AppTypography.c2.copyWith(
                      color: isSelected
                          ? AppColors.onFill
                          : colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: _textGap),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${day.date.day}',
                    maxLines: 1,
                    style: AppTypography.s2.copyWith(color: textColor),
                  ),
                ),
                const SizedBox(height: _textGap),
                Container(
                  key: dot == null ? null : dotKeyOf(day.date),
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    color: dot ?? Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
