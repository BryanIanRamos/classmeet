import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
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
/// The bar fills with the questions done, as v2's "Completed questions" bar:
/// the ones before this, `number - 1` of [total], and this one too once it is
/// [answered] (GQ: 37 of 370 on "Question 2 of 10", 74 once it is answered,
/// full after the last answer, INC-66); empty on question 1, 19 of 370 on
/// "Question 2 of 20", 352 on "Question 20 of 20". A Sage-500 fill with a
/// round end on the Grey-200 track (v2 also leaves Plume-50 under the first
/// 37 % of the track, a leftover of the recoloured instance: not drawn,
/// INC-60). The row
/// is 24 tall: the game mode (grey,
/// with its icon) and the type (Sage) side by side, and the hearts at the end.
/// The pills wrap onto a second line on a narrow screen or with large text.
///
/// The first pill follows [kind]: a game names its mode with the mode's icon
/// (QS2), a generated quiz says "AI-generated" (QS1) and mistake practice
/// "Mistake practice" (QS4), both without an icon, and an assigned quiz
/// "Assigned quiz" with the swords glyph (AQ1). Only a game shows hearts;
/// without them the row is the pills' 22, so the block is 70 tall (QS1, QS4)
/// instead of 72. A reader quiz has no row at all (RQ1: the block is the
/// bar's 16 in its 12 around, 40 tall).
class QuestionHeader extends StatelessWidget {
  const QuestionHeader({
    super.key,
    required this.number,
    required this.total,
    required this.mode,
    required this.typeLabel,
    required this.heartsLeft,
    this.kind = AttemptKind.game,
    this.maxHearts = Attempt.maxHearts,
    this.answered = false,
  }) : assert(total > 0),
       assert(number >= 0 && number <= total);

  /// The first pill of a generated quiz, of mistake practice and of an
  /// assigned quiz.
  static const generatedLabel = 'AI-generated';
  static const practiceLabel = 'Mistake practice';
  static const assignedLabel = 'Assigned quiz';

  /// The question being answered, from 1, of [total].
  final int number;
  final int total;
  final GameMode mode;
  final AttemptKind kind;

  /// "Multiple choice", "True or false", …
  final String typeLabel;
  final int heartsLeft;
  final int maxHearts;

  /// This question is over (its answer shows): it counts as done.
  final bool answered;

  /// Questions done, this one included once [answered]: what the bar fills
  /// with.
  int get done =>
      ((number <= 0 ? 0 : number - 1) + (answered ? 1 : 0)).clamp(0, total);

  /// The pills (and hearts) under the bar: every run but a reader quiz.
  bool get hasRow => kind != AttemptKind.readerQuiz;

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
          if (hasRow) ...[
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
                        label: switch (kind) {
                          AttemptKind.game => mode.label,
                          AttemptKind.generated ||
                          AttemptKind.readerQuiz => generatedLabel,
                          AttemptKind.mistakePractice => practiceLabel,
                          AttemptKind.assigned => assignedLabel,
                        },
                        icon: switch (kind) {
                          AttemptKind.game => gameModeIcon(mode),
                          AttemptKind.assigned => AppIcons.swords,
                          _ => null,
                        },
                        color: AppColors.grey100,
                        textColor: AppColors.grey500,
                      ),
                      QuizPill(label: typeLabel),
                    ],
                  ),
                ),
                if (kind.hasHearts) ...[
                  const SizedBox(width: heartsGap),
                  QuestionHearts(left: heartsLeft, max: maxHearts),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
