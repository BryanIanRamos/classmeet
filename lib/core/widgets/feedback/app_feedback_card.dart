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
///
/// [look] [AppFeedbackLook.large] is the v2 card (quiz frames QF1–QF6,
/// GQ, RQ2/RQ3, "Answer explanation"): see [AppFeedbackLook].
class AppFeedbackCard extends StatelessWidget {
  const AppFeedbackCard({
    super.key,
    required this.correct,
    required this.answer,
    this.explanation,
    this.source,
    this.points,
    this.look = AppFeedbackLook.compact,
  });

  /// True for "Nice work!", false for "Correct answer: …".
  final bool correct;

  /// The right option's text, without any letter: named after a wrong pick.
  final String answer;

  /// Why the right option is right; the card shows only the title without it.
  final String? explanation;

  /// Where the question came from, under the explanation.
  final String? source;

  /// Points earned: shows the "+10 points" chip when above 0 (compact look
  /// only; the v2 card has no chip).
  final int? points;

  final AppFeedbackLook look;

  /// Border width of the large card (in layout).
  static const largeBorderWidth = 1.0;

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

  /// The large card's title: "Correct!" or "Not quite".
  String get largeTitle => correct ? 'Correct!' : 'Not quite';

  /// The large card's body: "Correct answer: X." and the explanation, the
  /// same for a right and a wrong pick.
  String get largeBody {
    final explanation = this.explanation;
    return explanation == null
        ? 'Correct answer: $answer.'
        : 'Correct answer: $answer. $explanation';
  }

  @override
  Widget build(BuildContext context) {
    if (look == AppFeedbackLook.large) return _buildLarge(context);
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

  Widget _buildLarge(BuildContext context) {
    final colors = context.colors;
    final source = this.source;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: correct ? AppColors.sprout50 : AppColors.talon50,
          borderRadius: const BorderRadius.all(Radius.circular(radius)),
          border: Border.all(
            color: correct ? AppColors.grey300 : AppColors.talon500,
          ),
        ),
        child: Padding(
          // The border is laid out (INC-14): QF3's card is 1 + 12 + 20 + 12 +
          // 60 + 12 + 16 + 12 + 1 = 146 tall.
          padding: const EdgeInsets.all(padding + largeBorderWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    correct ? AppIcons.circleCheck : AppIcons.circleX,
                    size: iconSize,
                    color: correct ? AppColors.sprout700 : AppColors.talon500,
                  ),
                  const SizedBox(width: titleGap),
                  Expanded(
                    child: Text(
                      largeTitle,
                      style: AppTypography.b4.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: gap),
              Text(
                largeBody,
                style: AppTypography.b3.copyWith(color: colors.textPrimary),
              ),
              if (source != null) ...[
                const SizedBox(height: gap),
                Text(
                  source,
                  style: AppTypography.c1.copyWith(color: AppColors.grey500),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Which feedback card to draw.
enum AppFeedbackLook {
  /// v1 (125, 126, 15): always Sprout-50, "Nice work!" / "Correct answer: …"
  /// in B4 Sprout-700, C3 explanation and source, the optional points chip.
  compact,

  /// v2 (QF1–QF6, GQ, RQ2/RQ3): a right pick is Sprout-50 with a 1 Grey-300
  /// border and a Sprout-700 circle-check, a wrong one Talon-50 with a 1
  /// Talon-500 border and a Talon-500 circle-x; title "Correct!" / "Not
  /// quite" B4 Grey-900, body "Correct answer: X. …" B3 Grey-900, source C1
  /// Grey-500; radius 16, 12 inside and between rows, no chip.
  large,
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
