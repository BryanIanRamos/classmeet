import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../data/models/create.dart';

/// A question in the manual quiz editor's list (CP1, D-41; no frame,
/// INC-113): an `AppInfoRow` box with "Question 2 · True or false  ›" (S2),
/// the question (C1 Grey-500, two lines at most) and a status line: the
/// answer ("Answer: Keyboard · 3 wrong choices"), or what is missing with
/// the warning glyph. A tap opens the question; the trailing "more" button
/// ([onMore]) its actions (move, remove).
///
/// [marked] (preview or save was tapped while this question is not
/// finished, INC-116): the border turns Ember-500 and the status line, glyph
/// and text, Ember-700.
class ManualQuestionTile extends StatelessWidget {
  const ManualQuestionTile({
    super.key,
    required this.number,
    required this.question,
    required this.onTap,
    required this.onMore,
    this.marked = false,
  });

  /// 1-based.
  final int number;
  final ManualQuestion question;
  final VoidCallback onTap;
  final VoidCallback onMore;

  /// The editor marks this unfinished question as missing.
  final bool marked;

  /// What a question with no text yet says.
  static const noPrompt = 'No question yet';

  /// "Actions for question 2", read by screen readers on the more button.
  static String moreLabelOf(int number) => 'Actions for question $number';

  /// Glyph size on the status line.
  static const statusIconSize = 14.0;

  /// "Question 2 · True or false".
  static String titleOf(int number, ManualQuestion question) =>
      'Question $number · ${question.type.label}';

  /// The status line of a playable question: its answer, and for multiple
  /// choice how many wrong choices it has.
  static String answerOf(ManualQuestion question) {
    final answer = switch (question.type) {
      QuestionType.trueOrFalse =>
        question.isTrue ? ManualQuestion.trueLabel : ManualQuestion.falseLabel,
      _ => question.answer.trim(),
    };
    if (question.type != QuestionType.multipleChoice) return 'Answer: $answer';
    final wrong = question.filledWrongChoices.length;
    return 'Answer: $answer · $wrong wrong choice${wrong == 1 ? '' : 's'}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final issue = question.issue;
    final alert = marked && issue != null;
    final prompt = question.prompt.trim();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
        border: Border.all(
          color: alert ? AppColors.ember500 : AppColors.grey300,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppInfoRow.horizontalPadding + AppInfoRow.borderWidth,
                    AppInfoRow.verticalPadding + AppInfoRow.borderWidth,
                    0,
                    AppInfoRow.verticalPadding + AppInfoRow.borderWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${titleOf(number, question)}${AppInfoRow.chevron}',
                        style: AppTypography.s2.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppInfoRow.lineGap),
                      Text(
                        prompt.isEmpty ? noPrompt : prompt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c1.copyWith(
                          color: AppColors.grey500,
                        ),
                      ),
                      const SizedBox(height: AppInfoRow.lineGap),
                      Row(
                        children: [
                          Icon(
                            issue == null
                                ? AppIcons.circleCheck
                                : AppIcons.triangleAlert,
                            size: statusIconSize,
                            color: issue == null
                                ? colors.iconSuccess
                                : (alert
                                      ? AppColors.ember700
                                      : colors.iconWarning),
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              issue?.message ?? answerOf(question),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.c1.copyWith(
                                color: issue == null
                                    ? colors.textSecondary
                                    : (alert
                                          ? AppColors.ember700
                                          : colors.textWarning),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AppButton.icon(
            icon: AppIcons.ellipsisVertical,
            semanticLabel: moreLabelOf(number),
            onPressed: onMore,
            style: AppButtonStyle.clear,
            tone: AppButtonTone.neutral,
          ),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
    );
  }
}
