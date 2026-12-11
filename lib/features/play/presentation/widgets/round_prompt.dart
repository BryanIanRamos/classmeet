import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/boss_fight_round.dart';

/// A question as Boss Fight and Semester Rush ask it ([BossFightRound]): its
/// prompt, and on a true or false round the answer to judge, on a fill-in
/// round (or a hinted identification) the answer with hidden letters.
class RoundPrompt extends StatelessWidget {
  const RoundPrompt({super.key, required this.round});

  /// Above the answer a true or false round asks about.
  static const claimHeading = 'Is this the answer?';

  final BossFightRound round;

  /// Space between the letters of a fill-in pattern, so each blank reads
  /// as one.
  static const _patternSpacing = 3.0;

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
          if (claim != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              claimHeading,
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
          if (pattern != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              label:
                  'Hint: ${pattern.length} characters, '
                  '${pattern.replaceAll(BossFightRounds.blank, ' blank ')}',
              excludeSemantics: true,
              child: Text(
                pattern,
                style: AppTypography.h5.copyWith(
                  color: AppColors.sage700,
                  letterSpacing: _patternSpacing,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
