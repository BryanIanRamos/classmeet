import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/mistake.dart';

/// The card at the top of the Mistake Bank (frame 127, "Frame 1149"): a Sage
/// tile with a brain, "38 questions" over "Waiting to be mastered", the line
/// about mastering, the progress bar and "12 of 38 mastered", on Sage-50
/// (radius 16, padding 16, gap 8, no border).
///
/// The bar shows the true share, 12 of 38 (32 %). The design draws a bar of
/// five fixed segments at "40 %" (two filled, the last one longer), whatever
/// the numbers (INC-31, as INC-9); the fill is square-ended, as drawn, on the
/// rounded track.
///
/// The caption says what is left to do; once every question is mastered it
/// says so instead of "Waiting to be mastered" (not designed, provisional).
class MistakeSummaryCard extends StatelessWidget {
  const MistakeSummaryCard({super.key, required this.summary});

  final MistakeBankSummary summary;

  /// Copy (spec 127). "Twice" is [MistakeEntry.masteryStreak].
  static const explanation =
      'Practice missed questions until you answer each one correctly twice in '
      'a row.';
  static const waitingCaption = 'Waiting to be mastered';
  static const doneCaption = 'All mastered';

  /// Side of the Sage-100 tile and size of the brain in it (spec 127: a 40
  /// button with a 24 icon).
  static const tileSize = 40.0;
  static const iconSize = 24.0;

  /// Space between the parts of the card (spec 127: gap 8).
  static const gap = AppSpacing.xs;

  /// Space between the tile and the title (spec 127: gap 16).
  static const tileGap = AppSpacing.md;

  /// Space above and below the bar (spec 127: its frame has padding 4).
  static const barInset = AppSpacing.xxs;

  /// "38 questions".
  static String countLabel(MistakeBankSummary summary) =>
      countNoun(summary.total, 'question');

  /// "12 of 38 mastered".
  static String masteredLabel(MistakeBankSummary summary) =>
      '${summary.mastered} of ${summary.total} mastered';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final allMastered = summary.total > 0 && summary.mastered >= summary.total;
    return AppCard(
      color: AppColors.sage50,
      borderColor: null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: tileSize,
                height: tileSize,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.all(Radius.circular(AppRadii.xs)),
                ),
                child: Icon(
                  AppIcons.brain,
                  size: iconSize,
                  color: colors.iconSecondaryAccent,
                ),
              ),
              const SizedBox(width: tileGap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      countLabel(summary),
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      allMastered ? doneCaption : waitingCaption,
                      style: AppTypography.c3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: gap),
          Text(
            explanation,
            style: AppTypography.c1.copyWith(color: colors.textAccent),
          ),
          const SizedBox(height: gap),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: barInset),
            child: AppProgressBar(
              value: summary.fraction,
              flatFill: true,
              semanticLabel: 'Mastered',
            ),
          ),
          const SizedBox(height: gap),
          Text(
            masteredLabel(summary),
            style: AppTypography.c3.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
