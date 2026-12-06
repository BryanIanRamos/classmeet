import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../application/quiz_run_controller.dart';
import 'question_typed_answer.dart';

/// One row of the answer list: its text, how it looks, and, while it can
/// still be picked, which option it is.
final class QuestionOptionRow {
  const QuestionOptionRow({
    required this.label,
    required this.state,
    this.index,
  });

  final String label;
  final AppAnswerOptionState state;

  /// The option a tap picks; null for a row that only shows.
  final int? index;
}

/// The rows of the answer list in the state [run] is in.
///
/// - Answering (124, QS3): every option, the picked one in the v2 picked
///   look (Sage-100, a Plume-500 dot).
/// - Wrong (129): every option, the picked one Talon with a cross; the right
///   one stays hidden among the others.
/// - Correct (125, QF3): every option, the right one Sprout with a check.
/// - Revealed (QF4; 126 listed only the two): every option, the wrong pick
///   Talon with a cross and the right one Sprout with a check and an empty
///   ring, since the student did not pick it.
///
/// A typed question (GAP-16) has no options to list while it is answered; after
/// that its rows are what was typed and, once revealed, the right answer.
List<QuestionOptionRow> questionOptionRows(QuizRun run) {
  const idle = AppAnswerOptionState.idle;
  const right = AppAnswerOptionState.correct;
  const wrong = AppAnswerOptionState.wrong;
  const missed = AppAnswerOptionState.revealed;
  final question = run.question;
  final picked = run.selected;
  final correct = question.correctIndex;

  if (run.isTyped) {
    final typed = run.answerText;
    final said = QuestionOptionRow(label: typed, state: wrong);
    return switch (run.phase) {
      // The review (AQ3) shows no question: as answering.
      QuizRunPhase.answering || QuizRunPhase.review => const [],
      QuizRunPhase.correct => [QuestionOptionRow(label: typed, state: right)],
      QuizRunPhase.wrong ||
      QuizRunPhase.outOfHearts => [if (typed.isNotEmpty) said],
      QuizRunPhase.revealed => [
        if (typed.isNotEmpty && !run.isCorrect) said,
        QuestionOptionRow(label: run.correctText, state: missed),
      ],
    };
  }

  final options = question.options;
  return switch (run.phase) {
    QuizRunPhase.answering || QuizRunPhase.review => [
      for (var i = 0; i < options.length; i++)
        QuestionOptionRow(
          label: options[i],
          state: i == picked ? AppAnswerOptionState.picked : idle,
          index: i,
        ),
    ],
    QuizRunPhase.wrong || QuizRunPhase.outOfHearts => [
      for (var i = 0; i < options.length; i++)
        QuestionOptionRow(label: options[i], state: i == picked ? wrong : idle),
    ],
    QuizRunPhase.correct => [
      for (var i = 0; i < options.length; i++)
        QuestionOptionRow(
          label: options[i],
          state: i == correct ? right : idle,
        ),
    ],
    QuizRunPhase.revealed => [
      for (var i = 0; i < options.length; i++)
        QuestionOptionRow(
          label: options[i],
          state: i == correct
              ? missed
              : i == picked
              ? wrong
              : idle,
        ),
    ],
  };
}

/// The answer list of a question (frames 124-126, 129, "Frame 1198"): the
/// options 16 apart, or the answer box of a typed question.
///
/// Options can be picked only while the run takes an answer ([QuizRun.canAnswer]),
/// and are locked after checking. [typedKey] changes with each question and
/// each try, which empties the answer box of a typed question.
class QuestionOptions extends StatelessWidget {
  const QuestionOptions({
    super.key,
    required this.run,
    required this.onSelect,
    required this.onTyped,
    required this.onSubmitTyped,
  });

  final QuizRun run;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onTyped;
  final VoidCallback onSubmitTyped;

  /// Space between two options (spec 124: 16).
  static const gap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    if (run.isTyped && run.phase == QuizRunPhase.answering) {
      return QuestionTypedAnswer(
        key: ValueKey('typed-${run.index}-${run.tries}'),
        enabled: run.canAnswer,
        onChanged: onTyped,
        onSubmitted: onSubmitTyped,
      );
    }
    final rows = questionOptionRows(run);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: gap),
          AppAnswerOption(
            key: ValueKey('question-option-$i'),
            label: rows[i].label,
            state: rows[i].state,
            onTap: switch (rows[i].index) {
              final index? when run.canAnswer => () => onSelect(index),
              _ => null,
            },
          ),
        ],
      ],
    );
  }
}
