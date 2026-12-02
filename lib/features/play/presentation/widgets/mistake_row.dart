import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/mistake.dart';

/// A missed question in the Mistake Bank (frame 127, "Frame 27"): a book in
/// Sage-500, the question (Inter B1) over "ITE13 · Missed 3 times" (C1
/// Grey-500) and a Sage-500 chevron in a 40 square, on Grey-50 (radius 16,
/// padding 12, no border). The whole row is the button.
///
/// The line under the question names the class code of the bank. (The design's
/// fourth row says "Calculus", a subject the chips do not have: the sample uses
/// IS109, INC-32.)
///
/// The question may take a second line before it is cut: the design has room
/// for one, but a bank holds questions of any length. A question that is
/// mastered is not designed (the bank lists them after the others): it gets a
/// Sprout check in place of the book and "ITE13 · Mastered" for the count
/// (provisional).
class MistakeRow extends StatelessWidget {
  const MistakeRow({super.key, required this.entry, required this.onTap});

  final MistakeEntry entry;
  final VoidCallback onTap;

  /// Size of the book and the check, and of the chevron (spec 127: 24).
  static const iconSize = 24.0;

  /// Side of the square the chevron sits in (spec 127: a 40 button).
  static const chevronBox = 40.0;

  /// Space between the book and the text (spec 127: gap 12).
  static const iconGap = AppSpacing.sm;

  /// Lines of the question before it is cut.
  static const promptLines = 2;

  /// "ITE13 · Missed 3 times", or "ITE13 · Mastered".
  static String metaLabel(MistakeEntry entry) => entry.isMastered
      ? '${entry.classCode} · Mastered'
      : '${entry.classCode} · Missed ${countNoun(entry.missCount, 'time')}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // AppCard's own fill is the row's Grey-50.
    return AppCard(
      borderColor: null,
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            entry.isMastered ? AppIcons.circleCheck : AppIcons.bookOpen,
            size: iconSize,
            color: entry.isMastered
                ? colors.iconSuccess
                : colors.iconSecondaryAccent,
          ),
          const SizedBox(width: iconGap),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.prompt,
                  maxLines: promptLines,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.interB1.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  metaLabel(entry),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          SizedBox.square(
            dimension: chevronBox,
            child: Center(
              child: Icon(
                AppIcons.chevronRight,
                size: iconSize,
                color: colors.iconSecondaryAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
