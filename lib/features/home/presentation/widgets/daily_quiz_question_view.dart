import 'package:flutter/material.dart';

import '../../../../core/code/code_language.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_code_block.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../../../data/models/quiz.dart';
import 'daily_quiz_counter.dart';
import 'daily_quiz_info_card.dart';

/// One question of the daily quiz as the scrolling part of frame 15: the
/// counter, the question, the hint, the options and, under them, the "About
/// today's quiz" card.
///
/// Blocks are inset as in the design: the counter and the options 16 from
/// the content edge, the question and the hint 12; 24 between the options and
/// the card, 16 between options. The screen adds the 12 of the page itself.
///
/// Checking opens the answer page (AH5) in place of this view, so the
/// options only ever show the pick.
class DailyQuizQuestionView extends StatelessWidget {
  const DailyQuizQuestionView({
    super.key,
    required this.question,
    required this.number,
    required this.total,
    required this.selected,
    required this.onSelect,
  });

  final Question question;

  /// The question's place, from 1, of [total].
  final int number;
  final int total;

  /// The picked option, or null.
  final int? selected;
  final ValueChanged<int> onSelect;

  /// Space between two options.
  static const optionGap = AppSpacing.md;

  /// Space between the options and the info card under them.
  static const cardGap = AppSpacing.xl;

  /// The text of an option as the quiz shows it: its letter, then the answer.
  static String optionLabel(int index, String answer) =>
      '${String.fromCharCode(_firstLetter + index)}. $answer';

  static const _firstLetter = 0x41; // "A"

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final code = question.code;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DailyQuizCounter(
          number: number,
          total: total,
          category: question.category,
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Text(
            question.prompt,
            style: AppTypography.s1.copyWith(color: colors.textPrimary),
          ),
        ),
        // Code in the question (D-50), under it, as wide as the prompt.
        if (code != null && code.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: AppCodeBlock(
              code: code,
              language: CodeLanguage.fromName(question.codeLanguage),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Text(
            'Please select the correct answer',
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < question.options.length; i++) ...[
                if (i > 0) const SizedBox(height: optionGap),
                AppAnswerOption(
                  label: optionLabel(i, question.options[i]),
                  state: i == selected
                      ? AppAnswerOptionState.selected
                      : AppAnswerOptionState.idle,
                  onTap: () => onSelect(i),
                ),
              ],
              const SizedBox(height: cardGap),
              const DailyQuizInfoCard(),
            ],
          ),
        ),
      ],
    );
  }
}
