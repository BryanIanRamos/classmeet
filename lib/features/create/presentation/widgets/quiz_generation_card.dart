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
import '../../../../data/models/create.dart';

/// The quiz being made (frame 117, "Frame 1184"): the source with its class
/// on a Plume tile, a Grey-300 line, then "Preparing your quiz" with the
/// "AI-generated" pill, the progress bar and "10 questions · Mixed
/// difficulty".
class QuizGenerationCard extends StatelessWidget {
  const QuizGenerationCard({
    super.key,
    required this.title,
    required this.classLine,
    required this.setup,
    required this.progress,
  });

  /// "Week 2: Number Systems".
  final String title;

  /// "ITE13 · Introduction to Computing"; empty hides it.
  final String classLine;

  final QuizSetup setup;

  /// 0 to 1.
  final double progress;

  /// Side of the icon tile and the icon in it.
  static const tileSize = 40.0;
  static const iconSize = 24.0;

  /// Gap between the tile and the title (spec 117: gap 10).
  static const _tileGap = 10.0;

  /// Size of the pill's and the last line's icon.
  static const _smallIcon = 16.0;

  /// The bar of Home and Study is split into five segments.
  static const _segments = 5;

  /// "10 questions · Mixed difficulty".
  static String summaryOf(QuizSetup setup) =>
      '${countNoun(setup.questionCount, 'question')} · '
      '${setup.difficulty.label} difficulty';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A Container, so the line takes layout space, as in Figma.
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.grey300)),
            ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: tileSize,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.plume100,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadii.xs),
                      ),
                    ),
                    child: Icon(
                      AppIcons.clipboardCheck,
                      size: iconSize,
                      color: colors.iconAccent,
                    ),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.s1.copyWith(
                          color: AppColors.grey900,
                        ),
                      ),
                      if (classLine.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          classLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.c1.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Preparing your quiz',
                        style: AppTypography.b3.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const _AiPill(),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: AppProgressBar(
                    value: progress,
                    segments: _segments,
                    semanticLabel: 'Preparing your quiz',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      AppIcons.circleCheck,
                      size: _smallIcon,
                      color: colors.iconSecondaryAccent,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: Text(
                        summaryOf(setup),
                        style: AppTypography.c1.copyWith(
                          color: colors.textSecondaryAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "AI-generated" with sparkles on a Sky-100 pill, 24 tall.
class _AiPill extends StatelessWidget {
  const _AiPill();

  /// The space before the label (the spec's label starts with one).
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: const BoxDecoration(
        color: AppColors.sky100,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.xxl)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            AppIcons.sparkles,
            size: QuizGenerationCard._smallIcon,
            color: AppColors.sky900,
          ),
          const SizedBox(width: _gap),
          Text(
            'AI-generated',
            style: AppTypography.c3Bold.copyWith(color: AppColors.sky900),
          ),
        ],
      ),
    );
  }
}
