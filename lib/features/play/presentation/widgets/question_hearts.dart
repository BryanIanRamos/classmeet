import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The hearts of a run (frames 124-126, 129, "Frame 1282"): [max] 16 Lucide
/// hearts in Ember-300, 4 apart, one lost with every wrong answer.
///
/// The design draws only the five full hearts; a lost one is drawn in the
/// same glyph in Grey-300 (provisional: the design has no lost heart). Screen
/// readers hear "4 of 5 hearts left" once.
class QuestionHearts extends StatelessWidget {
  const QuestionHearts({super.key, required this.left, required this.max});

  /// Hearts still in play.
  final int left;

  /// Hearts at the start of the run.
  final int max;

  static const iconSize = 16.0;
  static const gap = AppSpacing.xxs;

  /// Colour of a heart in play (spec 124) and of a lost one (provisional).
  static const fullColor = AppColors.ember300;
  static const lostColor = AppColors.grey300;

  @override
  Widget build(BuildContext context) {
    final shown = left.clamp(0, max);
    return Semantics(
      label: '$shown of $max hearts left',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < max; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            Icon(
              AppIcons.heart,
              key: ValueKey('heart-$i'),
              size: iconSize,
              color: i < shown ? fullColor : lostColor,
            ),
          ],
        ],
      ),
    );
  }
}
