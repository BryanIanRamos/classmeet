import 'package:flutter/material.dart';

import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/planner.dart';

/// A row of AP8's "Daily plan": the day ("Fri" over "10"), the session
/// ("Trees · weakest topic" over "12 cards + 5 questions") and its length
/// ("20 min"), in a card with a Grey-300 outline, Grey-500 for the [next]
/// session.
///
/// Padding 10/12, gaps 12, radius 12, as drawn; the day C2 over S2 (drawn
/// 11/500 over 16/700) in a 36 column, the title B4 semibold (13/600), the
/// detail C1 (11/400), the length C2 (12/500).
class PlanSessionRow extends StatelessWidget {
  const PlanSessionRow({super.key, required this.session, this.next = false});

  static const dayWidth = 36.0;
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.sm,
    vertical: 10,
  );

  final PlanTask session;
  final bool next;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final secondary = AppTypography.c1.copyWith(color: colors.textSecondary);
    return Semantics(
      label:
          '${weekdayMonthDay(session.day)}, ${session.title}, '
          '${session.detail}, ${session.minutes} minutes',
      excludeSemantics: true,
      child: Container(
        padding: _padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(
            color: next ? AppColors.grey500 : AppColors.grey300,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: dayWidth,
              child: Column(
                children: [
                  Text(
                    weekdayShort(session.day),
                    maxLines: 1,
                    style: AppTypography.c2.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Text(
                    '${session.day.day}',
                    maxLines: 1,
                    style: AppTypography.s2.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    style: AppTypography.b4.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(session.detail, style: secondary),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '${session.minutes} min',
              style: AppTypography.c2.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
