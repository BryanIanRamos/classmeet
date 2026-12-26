import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/quiz.dart';
import 'question_code.dart';
import 'round_prompt.dart';

/// The question itself (frames 124-126, 129, "Frame 1257"): the topic in
/// capitals (B3 Grey-500) over the question (S1 Grey-900), 4 apart.
///
/// The design's "INTRO TO COMPUTING" is the topic of the question, or the
/// quiz it belongs to when the question has none ([category]); it is left out
/// when there is neither. Both texts wrap, so a long question or topic just
/// grows the block.
///
/// A question with code (D-50) shows it under the question as a code block
/// ([QuestionCode]), 12 below.
///
/// A question a Standard game turned into another type (D-37) adds what that
/// type needs under it: the answer to judge ([claim], true or false) or the
/// answer with hidden letters ([pattern], fill in the blanks).
class QuestionPrompt extends StatelessWidget {
  const QuestionPrompt({
    super.key,
    required this.prompt,
    this.category,
    this.claim,
    this.pattern,
    this.question,
  });

  final String prompt;

  /// The question, for its code (D-50); null shows none.
  final Question? question;

  /// The answer a turned true or false question asks about.
  final String? claim;

  /// The answer of a turned fill-in question, with hidden letters.
  final String? pattern;

  /// The topic above the question, shown in capitals.
  final String? category;

  /// Space between the topic and the question (spec 124: 4).
  static const gap = AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final category = this.category;
    final claim = this.claim;
    final pattern = this.pattern;
    final question = this.question;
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
        if (question != null && QuestionCode.has(question)) ...[
          const SizedBox(height: AppSpacing.sm),
          QuestionCode(question: question),
        ],
        if (claim != null) ...[
          const SizedBox(height: AppSpacing.sm),
          RoundClaim(claim: claim),
        ],
        if (pattern != null) ...[
          const SizedBox(height: AppSpacing.sm),
          RoundPattern(pattern: pattern),
        ],
      ],
    );
  }
}
