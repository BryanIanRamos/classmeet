import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/boss_fight_round.dart';
import 'question_code.dart';

/// A question as Boss Fight and Semester Rush ask it ([BossFightRound]): its
/// prompt, and on a true or false round the answer to judge, on a fill-in
/// round (or a hinted identification) the answer with hidden letters. Code
/// in the question (D-50) shows compact under the prompt ([QuestionCode]).
class RoundPrompt extends StatelessWidget {
  const RoundPrompt({super.key, required this.round});

  /// Above the answer a true or false round asks about.
  static const claimHeading = RoundClaim.heading;

  final BossFightRound round;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final claim = round.claim;
    final pattern = round.pattern;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              round.question.prompt,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
          ),
          if (QuestionCode.has(round.question)) ...[
            const SizedBox(height: AppSpacing.sm),
            QuestionCode(question: round.question, compact: true),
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
      ),
    );
  }
}

/// The answer a true or false round asks about: "Is this the answer?" (C1
/// Grey-500) over the answer (B1 Sage-900) on Sage-50 (radius 12, padding
/// 12). Boss Fight, Semester Rush and a Standard game turned into true or
/// false (D-37) show it under the question.
class RoundClaim extends StatelessWidget {
  const RoundClaim({super.key, required this.claim});

  final String claim;

  static const heading = 'Is this the answer?';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          heading,
          style: AppTypography.c1.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.sage50,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Text(
            claim,
            style: AppTypography.b1.copyWith(color: AppColors.sage900),
          ),
        ),
      ],
    );
  }
}

/// The answer with hidden letters ("K_y_o_r_", H5 Sage-700, spaced so each
/// blank reads as one), read out as "Hint: 8 characters, K blank y …".
class RoundPattern extends StatelessWidget {
  const RoundPattern({super.key, required this.pattern});

  final String pattern;

  /// Space between the letters, so each blank reads as one.
  static const _spacing = 3.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Hint: ${pattern.length} characters, '
          '${pattern.replaceAll(BossFightRounds.blank, ' blank ')}',
      excludeSemantics: true,
      child: Text(
        pattern,
        style: AppTypography.h5.copyWith(
          color: AppColors.sage700,
          letterSpacing: _spacing,
        ),
      ),
    );
  }
}
