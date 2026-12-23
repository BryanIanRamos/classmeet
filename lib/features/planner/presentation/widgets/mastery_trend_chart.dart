import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/learning_progress.dart';

/// AP9's "Mastery trend" bars: one bar per point, its height the score of a
/// 110 tall area, 10 apart, the label under each ("W1", or a weekday).
///
/// The lo-fi fills W1–W3 Sage-100 and W4–W7 Grey-50, which reads as a
/// placeholder; here every bar is Sage-100 and the latest ("now") Sage-500
/// (INC-92). The drawn bar radius 4 is below the radius scale (8 and up),
/// so it is a component constant. Labels C3 Grey-500.
class MasteryTrendChart extends StatelessWidget {
  const MasteryTrendChart({super.key, required this.points});

  static const height = 110.0;
  static const barRadius = 4.0;
  static const _gap = 10.0;
  static const _labelGap = 12.0;

  final List<TrendPoint> points;

  static Key barKeyOf(int index) => ValueKey('trend-bar-$index');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: [
        for (final p in points) '${p.label} ${(p.score * 100).round()}%',
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, point) in points.indexed) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: Container(
                      key: barKeyOf(i),
                      height: height * point.score.clamp(0.0, 1.0),
                      decoration: BoxDecoration(
                        color: i == points.length - 1
                            ? AppColors.sage500
                            : AppColors.sage100,
                        borderRadius: BorderRadius.circular(barRadius),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: _labelGap),
          Row(
            children: [
              for (final (i, point) in points.indexed) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(
                  child: Text(
                    point.label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.clip,
                    style: AppTypography.c3.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
