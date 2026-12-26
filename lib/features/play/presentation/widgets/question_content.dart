import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_feedback_card.dart';
import '../../../../data/models/attempt.dart';
import '../../../../data/models/comment.dart';
import '../../application/quiz_run_controller.dart';
import 'question_discussion.dart';
import 'question_header.dart';
import 'question_options.dart';
import 'question_prompt.dart';

/// The scrolling part of a question in every state (frames 124, 125, 126 and,
/// behind its sheet, 129): the header, the question with its answers, the
/// feedback card once the question is over, and, after a reveal, the class
/// discussion.
///
/// What shows follows [run]:
/// - answering (124, QS) and wrong (129): the question and its answers;
/// - correct (QF3): the answers and the large feedback card, "Correct!" (v2
///   drops 125's "+10 points" chip; the points still count);
/// - revealed (QF4): the answers, the card saying "Not quite", then, as 126
///   (INC-43), a divider and the discussion when the game settings say to
///   show comments ("Student comments", 123).
///
/// [feedbackKey] marks the feedback card, so the screen can scroll it into
/// view. The discussion's links call [onOpenDiscussion] (View all, Add a
/// comment), [onReply] or [onReport]; Helpful marks the comment on its own.
class QuestionContent extends StatelessWidget {
  const QuestionContent({
    super.key,
    required this.run,
    required this.onSelect,
    required this.onTyped,
    required this.onSubmitTyped,
    required this.onOpenDiscussion,
    required this.onReply,
    required this.onReport,
    this.feedbackKey,
  });

  final QuizRun run;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onTyped;
  final VoidCallback onSubmitTyped;
  final VoidCallback onOpenDiscussion;
  final VoidCallback onReply;
  final ValueChanged<Comment> onReport;
  final Key? feedbackKey;

  /// Padding around the question block (spec 124, "Frame 13": 12).
  static const blockPadding = AppSpacing.sm;

  /// Space between the question, the answers and the feedback card (spec 124
  /// and 125: 16).
  static const blockGap = AppSpacing.md;

  /// Space under the block of 126, above its divider (spec 126: 16).
  static const dividerPadding = AppSpacing.md;

  /// Whether the question is over and its feedback card shows.
  bool get showsFeedback =>
      run.phase == QuizRunPhase.correct || run.phase == QuizRunPhase.revealed;

  /// Whether the class discussion shows under the question: in a game only
  /// (QF2 and QF6, a generated quiz and mistake practice, have none).
  bool get showsDiscussion =>
      run.kind == AttemptKind.game &&
      run.phase == QuizRunPhase.revealed &&
      run.attempt.settings.showComments;

  @override
  Widget build(BuildContext context) {
    final question = run.question;
    final discussion = showsDiscussion;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(
          number: run.number,
          total: run.total,
          mode: run.mode,
          kind: run.kind,
          typeLabel: question.type.label,
          heartsLeft: run.heartsLeft,
          answered: showsFeedback,
        ),
        // A Container, not a DecoratedBox: its border adds to the padding, as
        // Figma's in-layout stroke does (367 tall in 126: 16 below the card,
        // then the 1 line).
        Container(
          padding: EdgeInsets.fromLTRB(
            blockPadding,
            blockPadding,
            blockPadding,
            discussion ? dividerPadding : blockPadding,
          ),
          decoration: BoxDecoration(
            border: discussion
                ? const Border(bottom: BorderSide(color: AppColors.grey200))
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              QuestionPrompt(
                prompt: question.prompt,
                category: question.category ?? run.quiz.title,
                claim: question.claim,
                pattern: question.pattern,
                question: question,
              ),
              const SizedBox(height: blockGap),
              QuestionOptions(
                run: run,
                onSelect: onSelect,
                onTyped: onTyped,
                onSubmitTyped: onSubmitTyped,
              ),
              if (showsFeedback) ...[
                const SizedBox(height: blockGap),
                AppFeedbackCard(
                  key: feedbackKey,
                  correct: run.phase == QuizRunPhase.correct,
                  answer: run.correctText,
                  explanation: question.explanation,
                  source: question.sourceLabel,
                  look: AppFeedbackLook.large,
                ),
              ],
            ],
          ),
        ),
        if (discussion)
          QuestionDiscussion(
            questionId: question.id,
            onOpen: onOpenDiscussion,
            onReply: onReply,
            onReport: onReport,
          ),
      ],
    );
  }
}
