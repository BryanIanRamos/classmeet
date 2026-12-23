import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/attempt.dart';

/// This attempt against the one before it (frame 132, "Frame 1266"):
/// "Previous attempt 12/20 · 60%" at the start and "This attempt 16/20 · 80%"
/// at the end, the bar, and "+20 percentage points since last time" under it.
///
/// A Sprout-300 outline (1) around a card that fades from Sprout-50 to
/// Sprout-100 under soft clouds ([AppImages.playAttemptCard], covering the
/// card; the gradient shows until it loads), radius 16 and 21 of padding all
/// round, the parts 8 apart. The
/// previous attempt is Grey-500 C3; this attempt is Sprout-900 C3 Medium.
///
/// The bar shows the true share of this attempt (80 %) as a square-ended
/// Sprout-700 fill on a Sprout-300 track. The design draws five fixed
/// segments at "40 %", which is neither attempt (INC-34, as INC-9); the
/// previous attempt is in the words only.
///
/// Not everything the card says is designed. A first attempt has nothing to
/// compare with, so the card holds "This attempt" alone, at the start, with
/// no line under the bar; and the line "+N percentage points since last time"
/// is drawn for an improvement only, so it is left out when the score is the
/// same or lower (GAP-38).
class ResultsComparisonCard extends StatelessWidget {
  const ResultsComparisonCard({
    super.key,
    required this.attempt,
    this.previous,
  });

  /// The attempt just finished.
  final Attempt attempt;

  /// The attempt before it on the same quiz, if there was one.
  final Attempt? previous;

  static const previousLabel = 'Previous attempt';
  static const currentLabel = 'This attempt';

  /// Padding inside the outline (spec "Frame 1266": the content starts 21 in,
  /// which is the 1 outline and 20 of padding).
  static const padding = AppSpacing.lg;

  /// Space between the scores, the bar and the line under it (spec "Frame
  /// 1330": gap 8).
  static const gap = AppSpacing.xs;

  /// Space above and below the bar (spec "Frame 1147": padding 4).
  static const barInset = AppSpacing.xxs;

  /// Size of the icon of the line, and the space after it (spec "Frame 1186":
  /// 16 and gap 4).
  static const iconSize = 16.0;
  static const iconGap = AppSpacing.xxs;

  /// Where the fill reaches Sprout-100, as a share of the card's height: the
  /// design's glow darkens the card from the top (measured on the frame's
  /// render).
  static const gradientEnd = 0.7;

  /// "16/20 · 80%".
  static String scoreLabel(Attempt attempt) =>
      '${attempt.correctCount}/${attempt.total} · ${attempt.percent}%';

  /// The percentage points this attempt is above the previous one, or null
  /// when there is no previous attempt or it was not beaten.
  int? get improvement {
    final before = previous;
    if (before == null) return null;
    final points = attempt.percent - before.percent;
    return points > 0 ? points : null;
  }

  /// "+20 percentage points since last time", "+1 percentage point ...".
  static String improvementLabel(int points) =>
      '+$points ${nounFor(points, 'percentage point')} since last time';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final before = previous;
    final points = improvement;
    // A Container, not a DecoratedBox and a Padding: it lays the outline out
    // inside the padding, so the content starts 21 in, as the design has it.
    return Container(
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sprout50, AppColors.sprout100],
          stops: [0, gradientEnd],
        ),
        // The art file is about as wide in pixels as the card on a 3x
        // phone, so it is decoded as it is.
        image: DecorationImage(
          image: AssetImage(AppImages.playAttemptCard.path),
          fit: BoxFit.cover,
        ),
        border: Border.all(color: AppColors.sprout300),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (before != null) ...[
                Expanded(
                  child: _Score(
                    label: previousLabel,
                    value: scoreLabel(before),
                    labelStyle: AppTypography.c3,
                    color: colors.textSecondary,
                    alignment: CrossAxisAlignment.start,
                  ),
                ),
                const SizedBox(width: gap),
              ],
              Expanded(
                child: _Score(
                  label: currentLabel,
                  value: scoreLabel(attempt),
                  labelStyle: AppTypography.c3Medium,
                  color: AppColors.sprout900,
                  alignment: before != null
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                ),
              ),
            ],
          ),
          const SizedBox(height: gap),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: barInset),
            child: AppProgressBar(
              value: attempt.percent / 100,
              color: AppColors.sprout700,
              trackColor: AppColors.sprout300,
              flatFill: true,
              semanticLabel: currentLabel,
            ),
          ),
          if (points != null) ...[
            const SizedBox(height: gap),
            Row(
              children: [
                const Icon(
                  AppIcons.trendingUp,
                  size: iconSize,
                  color: AppColors.sprout700,
                ),
                const SizedBox(width: iconGap),
                Flexible(
                  child: Text(
                    improvementLabel(points),
                    style: AppTypography.c1.copyWith(
                      color: AppColors.sprout700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A label over a score, both in one style and colour.
class _Score extends StatelessWidget {
  const _Score({
    required this.label,
    required this.value,
    required this.labelStyle,
    required this.color,
    required this.alignment,
  });

  final String label;
  final String value;
  final TextStyle labelStyle;
  final Color color;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final style = labelStyle.copyWith(color: color);
    final textAlign = alignment == CrossAxisAlignment.end
        ? TextAlign.end
        : TextAlign.start;
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label, textAlign: textAlign, style: style),
        Text(value, textAlign: textAlign, style: style),
      ],
    );
  }
}
