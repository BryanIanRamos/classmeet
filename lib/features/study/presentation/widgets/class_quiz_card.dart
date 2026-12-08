import 'package:flutter/material.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../data/models/classroom.dart';

/// One quiz on a class's Quizzes tab (CF4): the title with its status on
/// the right ("To do" filled, "Done" / "Missed" grey), a line of facts, and
/// the quiz's action: "Start" (practice) or "View details" (graded) while
/// it is to do, "Review answers" once a graded quiz's answers unlock.
///
/// A 1 Grey-300 outline, radius 16 (drawn 14), padded 14, 6 between the
/// lines. Lo-fi type (INC-86): title B3 bold (drawn 14/700), facts C1
/// Grey-500 (drawn 12), the status a tiny badge (drawn 22, radius 12; "Done"
/// on Grey-200 for Grey-50), the action a small button (drawn 29–31).
class ClassQuizCard extends StatelessWidget {
  const ClassQuizCard({
    super.key,
    required this.quiz,
    required this.now,
    this.onOpen,
    this.onReview,
  });

  final ClassQuiz quiz;

  /// For "Due tonight".
  final DateTime now;

  /// "Start" / "View details": the quiz's page (CF5).
  final VoidCallback? onOpen;

  /// "Review answers": its missed items (127).
  final VoidCallback? onReview;

  static const startLabel = 'Start';
  static const detailsLabel = 'View details';
  static const reviewLabel = 'Review answers';
  static const _padding = 14.0;
  static const _lineGap = 6.0;

  /// "Practice · 5 items · Due tonight, 11:59 PM", "Graded · 20 items · 30
  /// min · Due Fri, Oct 10", "Graded · 18/20 · Answers and comments
  /// unlocked", "Practice · Unlimited attempts · Best 80%", "Graded · Closed
  /// Oct 2" (CF4). A graded quiz done before its answers unlock reads
  /// "Answers unlock after the due date" (GAP-62).
  static String factsOf(ClassQuiz quiz, DateTime now) {
    final graded = quiz.mode == ClassQuizMode.graded;
    return [
      quiz.mode.label,
      ...switch (quiz.status) {
        ClassQuizStatus.toDo => [
          if (quiz.itemCount case final n?) countNoun(n, 'item'),
          if (quiz.timeLimit case final limit?) '${limit.inMinutes} min',
          if (quiz.dueAt case final due?)
            sameDay(due, now)
                ? 'Due tonight, ${clockTime(due)}'
                : 'Due ${weekdayMonthDay(due)}',
        ],
        ClassQuizStatus.done when graded => [
          if ((quiz.score, quiz.itemCount) case (final s?, final n?)) '$s/$n',
          quiz.answersUnlocked
              ? 'Answers and comments unlocked'
              : 'Answers unlock after the due date',
        ],
        ClassQuizStatus.done => [
          switch (quiz.attempts) {
            null => 'Unlimited attempts',
            final n => countNoun(n, 'attempt'),
          },
          if (quiz.bestPercent case final p?) 'Best $p%',
        ],
        ClassQuizStatus.missed => [
          if (quiz.closedAt case final closed?) 'Closed ${monthDay(closed)}',
        ],
      },
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final toDo = quiz.status == ClassQuizStatus.toDo;
    final review =
        quiz.status == ClassQuizStatus.done &&
        quiz.mode == ClassQuizMode.graded &&
        quiz.answersUnlocked;
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quiz.title,
                  style: AppTypography.b3Bold.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppBadge(
                label: quiz.status.label,
                tone: toDo ? AppBadgeTone.accent : AppBadgeTone.neutral,
                style: toDo ? AppBadgeStyle.filled : AppBadgeStyle.soft,
              ),
            ],
          ),
          const SizedBox(height: _lineGap),
          Text(
            factsOf(quiz, now),
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
          if (toDo || review) ...[
            const SizedBox(height: _lineGap),
            Align(
              alignment: Alignment.centerLeft,
              child: toDo
                  ? AppButton(
                      label: quiz.mode == ClassQuizMode.practice
                          ? startLabel
                          : detailsLabel,
                      size: AppButtonSize.small,
                      onPressed: onOpen,
                    )
                  : AppButton(
                      label: reviewLabel,
                      size: AppButtonSize.small,
                      style: AppButtonStyle.outline,
                      tone: AppButtonTone.neutral,
                      onPressed: onReview,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
