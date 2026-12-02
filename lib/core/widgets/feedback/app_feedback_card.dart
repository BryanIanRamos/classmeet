import 'package:flutter/material.dart';

import '../../assets/app_icons.dart';
import '../../format/count_noun.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

/// What a quiz says after "Check answer" (Play frames 125 and 126, "Frame
/// 1173", and the daily quiz, 15): "Nice work!" for a right answer, "Correct
/// answer: …" naming the right option for a wrong one, then the explanation
/// and where the question came from.
///
/// Always Sprout, because it is about the right answer: a Sprout-50 card,
/// radius 16, 12 inside and 12 between rows. The title row has a 16 Sprout-700
/// circle-check and a B4 Sprout-700 title, 12 apart. [points] adds 125's
/// "+10 points" chip at the end of that row (Sprout-300, C3 Grey-900, radius
/// 12, 4 and 8 of padding). The [explanation] is C3 Grey-900 and the [source]
/// ("Based on your Week 1: Computer Basics Reviewer") C3 in black at 50 %,
/// each a row of its own when given. The height follows the content: 112 for
/// 125's card, 110 for 126's (no chip, so its row is 20 tall, not 22).
///
/// The card is a live region, so screen readers announce it when it appears.
class AppFeedbackCard extends StatelessWidget {
  const AppFeedbackCard({
    super.key,
    required this.correct,
    required this.answer,
    this.explanation,
    this.source,
    this.points,
  });

  /// True for "Nice work!", false for "Correct answer: …".
  final bool correct;

  /// The right option's text, without any letter: named after a wrong pick.
  final String answer;

  /// Why the right option is right; the card shows only the title without it.
  final String? explanation;

  /// Where the question came from, under the explanation.
  final String? source;

  /// Points earned: shows the "+10 points" chip when above 0.
  final int? points;

  /// Icon size (spec 125: 16).
  static const iconSize = 16.0;

  /// Corner radius of the card.
  static const radius = AppRadii.md;

  /// Padding inside the card, and the gap between its rows (spec 125: 12).
  static const padding = AppSpacing.sm;
  static const gap = AppSpacing.sm;

  /// Gap between the icon and the title, and before the points chip.
  static const titleGap = AppSpacing.sm;

  /// "Nice work!" or "Correct answer: …" (125, 126).
  String get title => correct ? 'Nice work!' : 'Correct answer: $answer';

  /// The chip's text, e.g. "+10 points"; null without points.
  String? get pointsLabel {
    final points = this.points;
    if (points == null || points <= 0) return null;
    return '+${countNoun(points, 'point')}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final explanation = this.explanation;
    final source = this.source;
    final chip = pointsLabel;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.sprout50,
          borderRadius: BorderRadius.all(Radius.circular(radius)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    AppIcons.circleCheck,
                    size: iconSize,
                    color: AppColors.sprout700,
                  ),
                  const SizedBox(width: titleGap),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.b4.copyWith(
                        color: AppColors.sprout700,
                      ),
                    ),
                  ),
                  if (chip != null) ...[
                    const SizedBox(width: titleGap),
                    _PointsChip(label: chip),
                  ],
                ],
              ),
              if (explanation != null) ...[
                const SizedBox(height: gap),
                Text(
                  explanation,
                  style: AppTypography.c3.copyWith(color: colors.textPrimary),
                ),
              ],
              if (source != null) ...[
                const SizedBox(height: gap),
                Text(
                  source,
                  style: AppTypography.c3.copyWith(color: AppColors.black50),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The "+10 points" chip of 125 ("Frame 1277"): Sprout-300, radius 12, 4 above
/// and below and 8 at the sides, C3 Grey-900.
class _PointsChip extends StatelessWidget {
  const _PointsChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey('feedback-points'),
      decoration: const BoxDecoration(
        color: AppColors.sprout300,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.sm)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          label,
          maxLines: 1,
          style: AppTypography.c3.copyWith(color: context.colors.textPrimary),
        ),
      ),
    );
  }
}
