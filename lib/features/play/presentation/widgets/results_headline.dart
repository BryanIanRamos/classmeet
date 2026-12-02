import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// What the results say under the celebration art (frame 132, "Frame 1265"):
/// "Nice work!" over "You're making progress. Keep it going!", and the two
/// reward chips, "+8 study points" and "+40 XP".
///
/// The title is S1 and the line B3 Grey-500, centred with 16 at the sides; the
/// chips (C3, a 16 icon and the text, radius 12, 4 above and below and 8 at
/// the sides) are 12 apart, centred, under them: study points on Sprout-300
/// with a Sprout-900 star, XP on Talon-300 with a Talon-700 bolt.
///
/// The design has this one message for every score. A low score has no copy of
/// its own, so it gets the same words, and so does a first attempt, which has
/// no progress to speak of (GAP-38). A chip for nothing earned ("+0 XP") is
/// left out; with neither, the row is gone.
class ResultsHeadline extends StatelessWidget {
  const ResultsHeadline({
    super.key,
    required this.studyPoints,
    required this.xp,
  });

  /// What the attempt earned, as the attempt holds it.
  final int studyPoints;
  final int xp;

  static const title = 'Nice work!';
  static const message = "You're making progress. Keep it going!";

  /// Space between the lines and the chips (spec "Frame 1265": gap 12), and
  /// between the two chips (spec "Frame 1291": gap 12).
  static const gap = AppSpacing.sm;

  /// Space at the sides of the two lines (spec "Frame 1209": padding 16).
  static const lineInset = AppSpacing.md;

  /// "+8 study points", "+1 study point".
  static String studyPointsLabel(int points) =>
      '+$points study ${nounFor(points, 'point')}';

  /// "+40 XP".
  static String xpLabel(int xp) => '+$xp XP';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final chips = [
      if (studyPoints > 0)
        _RewardChip(
          icon: AppIcons.star,
          label: studyPointsLabel(studyPoints),
          fill: AppColors.sprout300,
          color: AppColors.sprout900,
        ),
      if (xp > 0)
        _RewardChip(
          icon: AppIcons.zap,
          label: xpLabel(xp),
          fill: AppColors.talon300,
          color: AppColors.talon700,
        ),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: lineInset),
          child: Column(
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.s1.copyWith(color: colors.textPrimary),
                ),
              ),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.b3.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: gap),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: gap,
            runSpacing: AppSpacing.xs,
            children: chips,
          ),
        ],
      ],
    );
  }
}

/// A reward pill: an icon and its text on a tinted fill.
class _RewardChip extends StatelessWidget {
  const _RewardChip({
    required this.icon,
    required this.label,
    required this.fill,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color fill;
  final Color color;

  /// Size of the icon, and the space between it and the text (spec "Frame
  /// 1277": 16 and gap 4).
  static const iconSize = 16.0;
  static const gap = AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.sm)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: iconSize, color: color),
            const SizedBox(width: gap),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.c3.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
