import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// The question itself (frames 124-126, 129, "Frame 1257"): the topic in
/// capitals (B3 Grey-500) over the question (S1 Grey-900), 4 apart.
///
/// The design's "INTRO TO COMPUTING" is the topic of the question, or the
/// quiz it belongs to when the question has none ([category]); it is left out
/// when there is neither. Both texts wrap, so a long question or topic just
/// grows the block.
class QuestionPrompt extends StatelessWidget {
  const QuestionPrompt({super.key, required this.prompt, this.category});

  final String prompt;

  /// The topic above the question, shown in capitals.
  final String? category;

  /// Space between the topic and the question (spec 124: 4).
  static const gap = AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = this.category;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (category != null && category.trim().isNotEmpty) ...[
          Text(
            category.toUpperCase(),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: gap),
        ],
        Text(
          prompt,
          style: AppTypography.s1.copyWith(color: colors.textPrimary),
        ),
      ],
    );
  }
}
