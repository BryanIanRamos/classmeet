import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/attempt.dart';
import '../../../../data/models/quiz.dart';
import 'question_hearts.dart';
import 'quiz_mode_row.dart';
import 'quiz_pill.dart';

/// The top of a question (frames 124-126, 129; v2 QS/QF "Progress and quiz
/// mode"): the progress bar, and under it the game mode, the question type and
/// the hearts.
///
/// 12 around, the bar 4 above and below its 8, 8 between the bar and the row.
/// The bar fills with the questions already done, `number - 1` of [total], as
/// v2's "Completed questions" bar: empty on question 1, 19 of 370 on "Question
/// 2 of 20", 352 on "Question 20 of 20"; a Sage-500 fill with a round end on
/// the Grey-200 track (v2 also leaves Plume-50 under the first 37 % of the
/// track, a leftover of the recoloured instance: not drawn, INC-60). The row
/// is 24 tall: the game mode (grey,
/// with its icon) and the type (Sage) side by side, and the hearts at the end.
/// The pills wrap onto a second line on a narrow screen or with large text.
class QuestionHeader extends StatelessWidget {
  const QuestionHeader({
    super.key,
    required this.number,
    required this.total,
    required this.mode,
    required this.typeLabel,
    required this.heartsLeft,
    this.maxHearts = Attempt.maxHearts,
  }) : assert(total > 0),
       assert(number >= 0 && number <= total);

  /// The question being answered, from 1, of [total].
  final int number;
  final int total;
  final GameMode mode;

  /// "Multiple choice", "True or false", …
  final String typeLabel;
  final int heartsLeft;
  final int maxHearts;

  /// Questions finished before this one: what the bar fills with.
  int get done => number <= 0 ? 0 : number - 1;

  /// Padding around the block (spec 124: 12).
  static const padding = AppSpacing.sm;

  /// Space around the bar, and between the bar and the row.
  static const barPadding = AppSpacing.xxs;
  static const rowGap = AppSpacing.xs;

  /// Space between the pills, between wrapped pills, and before the hearts.
  static const pillGap = AppSpacing.sm;
  static const pillRunGap = AppSpacing.xxs;
  static const heartsGap = AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(padding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: barPadding),
            child: AppProgressBar(
              value: done / total,
              semanticLabel: 'Quiz progress',
            ),
          ),
          const SizedBox(height: rowGap),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: pillGap,
                  runSpacing: pillRunGap,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    QuizPill(
                      label: mode.label,
                      icon: gameModeIcon(mode),
                      color: AppColors.grey100,
                      textColor: AppColors.grey500,
                    ),
                    QuizPill(label: typeLabel),
                  ],
                ),
              ),
              const SizedBox(width: heartsGap),
              QuestionHearts(left: heartsLeft, max: maxHearts),
            ],
          ),
        ],
      ),
    );
  }
}
