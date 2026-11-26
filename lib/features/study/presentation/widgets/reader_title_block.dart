import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';

/// The top of the reader (frames 87–89, "Frame 1234"): the material's title
/// and class over a reading-progress bar, with the "40% read" badge.
///
/// The S1 title and the B3 grey class line ("ITE13 · Introduction to
/// Computing") on the left, the tiny grey badge on the right, 10 apart; 10
/// below them the 8 high Sage bar, with 4 above and below it; its fill ends
/// square, as the design clips it.
class ReaderTitleBlock extends StatelessWidget {
  const ReaderTitleBlock({
    super.key,
    required this.title,
    required this.subtitle,
    required this.readFraction,
  });

  final String title;

  /// The class line; null leaves it out.
  final String? subtitle;

  /// Share read, 0 to 1.
  final double readFraction;

  /// Space between the text and the badge, and above the bar.
  static const gap = 10.0;

  /// "40% read".
  static String readLabel(double fraction) =>
      '${(fraction * 100).round()}% read';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = readLabel(readFraction);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (subtitle case final line?)
                    Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.b3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: gap),
            AppBadge(label: label, tone: AppBadgeTone.neutral),
          ],
        ),
        const SizedBox(height: gap),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          child: AppProgressBar(
            value: readFraction,
            flatFill: true,
            semanticLabel: label,
          ),
        ),
      ],
    );
  }
}
