import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';

/// The table of the quiz's settings on the preview (frame 116, "Frame
/// 1168"): a label (B3 Grey-500) and its value (C1 Plume-500) per row, on a
/// Grey-50 card (Grey-300 outline, radius 16, padding 4), with a Grey-200
/// line under every row but the last.
///
/// A row is 37 tall (36 without its line). Long values wrap to the right of
/// the label, at most [maxLines] lines.
class QuizSummaryTable extends StatelessWidget {
  const QuizSummaryTable({super.key, required this.rows});

  /// Label and value, in order.
  final List<(String, String)> rows;

  /// The most lines a value takes.
  static const maxLines = 3;

  /// Gap between a label and its value (spec 116: gap 12).
  static const gap = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, (label, value)) in rows.indexed)
            // A Container, so the line takes layout space, as in Figma.
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: index == rows.length - 1
                  ? null
                  : const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.grey200),
                      ),
                    ),
              child: MergeSemantics(
                child: Row(
                  children: [
                    Text(
                      label,
                      style: AppTypography.b3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: gap),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        maxLines: maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c1.copyWith(
                          color: colors.textAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
