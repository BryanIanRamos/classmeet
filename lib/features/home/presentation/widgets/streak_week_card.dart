import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/streak.dart';

/// How one day of the week shows on [StreakWeekCard].
enum StreakDayState {
  /// Studied, before today: a Sage-100 circle with a Plume check.
  studied,

  /// Today, studied: a Sage-500 circle with a white check.
  todayStudied,

  /// Today, not studied yet: a white circle ringed Sage-500 (provisional,
  /// GAP-50).
  today,

  /// Not studied, before today: a white circle with a dash (provisional,
  /// GAP-50; drawn like an upcoming day, its label stays dark).
  missed,

  /// After today: a white circle with a Grey-300 ring and a dash, the label
  /// Grey-500.
  upcoming,
}

/// The "Weekly activity" card of SS1: "This week" (S1) over "6 of 7 days
/// studied" (B3 Grey-500), one column per day from Monday ("Mon" over a
/// 36 circle), and the legend ("✓ Studied", "Today: Sat"). Grey-50 with a
/// Grey-300 border, radius 16, 17 above and below, 15 at the sides, 13
/// between the blocks.
class StreakWeekCard extends StatelessWidget {
  const StreakWeekCard({super.key, required this.streak, required this.today});

  final Streak streak;

  /// Now, from the clock: picks the week and today's circle.
  final DateTime today;

  static const title = 'This week';
  static const studiedLegend = 'Studied';
  static const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Padding (spec "Weekly activity": 17 above and below, 15 at the sides).
  static const padding = EdgeInsets.symmetric(horizontal: 15, vertical: 17);

  /// Space between the summary, the days and the legend (spec: 13).
  static const blockGap = 13.0;

  /// Space between the two summary lines (spec: 2).
  static const summaryGap = 2.0;

  /// Space between two days, and between a day's name and circle (spec: 5).
  static const dayGap = 5.0;

  static const circleSize = 36.0;
  static const checkSize = 16.0;
  static const legendCheckSize = 14.0;

  /// Space inside a legend item and between the two items (spec: 5, 14).
  static const legendIconGap = 5.0;
  static const legendGap = 14.0;

  /// The seven days of [today]'s week, Monday first, at midnight.
  static List<DateTime> weekOf(DateTime today) {
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    return [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
  }

  /// How [day] shows in [today]'s week.
  static StreakDayState stateOf(Streak streak, DateTime day, DateTime today) {
    final date = DateTime(day.year, day.month, day.day);
    final now = DateTime(today.year, today.month, today.day);
    final studied = streak.studiedOn(date);
    if (date == now) {
      return studied ? StreakDayState.todayStudied : StreakDayState.today;
    }
    if (date.isAfter(now)) return StreakDayState.upcoming;
    return studied ? StreakDayState.studied : StreakDayState.missed;
  }

  /// "6 of 7 days studied" (this week's study days).
  static String summaryOf(Streak streak, DateTime today) {
    final studied = weekOf(today).where(streak.studiedOn).length;
    return '$studied of 7 days studied';
  }

  /// "Today: Sat".
  static String todayLabelOf(DateTime today) =>
      'Today: ${dayNames[today.weekday - 1]}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final week = weekOf(today);
    return AppCard(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppTypography.s1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: summaryGap),
          Text(
            summaryOf(streak, today),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: blockGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: dayGap),
                Expanded(
                  child: _Day(
                    name: dayNames[i],
                    state: stateOf(streak, week[i], today),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: blockGap),
          Wrap(
            spacing: legendGap,
            runSpacing: dayGap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    AppIcons.check,
                    size: legendCheckSize,
                    color: AppColors.plume500,
                  ),
                  const SizedBox(width: legendIconGap),
                  Text(
                    studiedLegend,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                todayLabelOf(today),
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One day: its name over its circle, read as "Mon, studied".
class _Day extends StatelessWidget {
  const _Day({required this.name, required this.state});

  final String name;
  final StreakDayState state;

  static const _dash = '–';

  String get _meaning => switch (state) {
    StreakDayState.studied => 'studied',
    StreakDayState.todayStudied => 'today, studied',
    StreakDayState.today => 'today, not studied yet',
    StreakDayState.missed => 'not studied',
    StreakDayState.upcoming => 'upcoming',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (Color fill, Color? ring, Color mark) = switch (state) {
      StreakDayState.studied => (AppColors.sage100, null, AppColors.plume500),
      StreakDayState.todayStudied => (
        AppColors.sage500,
        null,
        AppColors.onFill,
      ),
      StreakDayState.today => (
        AppColors.white,
        AppColors.sage500,
        colors.textSecondary,
      ),
      StreakDayState.missed || StreakDayState.upcoming => (
        AppColors.white,
        AppColors.grey300,
        colors.textSecondary,
      ),
    };
    final checked =
        state == StreakDayState.studied || state == StreakDayState.todayStudied;
    return Semantics(
      label: '$name, $_meaning',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: AppTypography.c1.copyWith(
              color: state == StreakDayState.upcoming
                  ? colors.textSecondary
                  : colors.textPrimary,
            ),
          ),
          const SizedBox(height: StreakWeekCard.dayGap),
          // The circle keeps its size and fits narrow columns by scaling.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: StreakWeekCard.circleSize,
              height: StreakWeekCard.circleSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: ring == null ? null : Border.all(color: ring),
              ),
              child: checked
                  ? Icon(
                      AppIcons.check,
                      size: StreakWeekCard.checkSize,
                      color: mark,
                    )
                  : Text(_dash, style: AppTypography.c2.copyWith(color: mark)),
            ),
          ),
        ],
      ),
    );
  }
}
