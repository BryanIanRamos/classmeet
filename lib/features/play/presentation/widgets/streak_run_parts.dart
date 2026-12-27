import 'package:flutter/material.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/quiz.dart';
import '../../application/missed_answer.dart';
import '../../application/streak_run_controller.dart';
import 'question_code.dart';

/// The parts a Streak Run (PP6, PP7) and a Streak Run race (D-37) share:
/// the lives, the clock bar, the answer boxes and the result tiles.

/// The lives as dots (PP6): Sage-500 for a life left, Sage-100 for one
/// lost.
class StreakLives extends StatelessWidget {
  const StreakLives({
    super.key,
    required this.lives,
    this.size = StreakLives.dotSize,
  });

  final int lives;

  /// A dot's size; smaller in a racer's card.
  final double size;

  /// A life dot (PP6: 22).
  static const dotSize = 22.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${countNoun(lives, 'life', 'lives')} left',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < StreakRunRules.lives; i++) ...[
          if (i > 0)
            SizedBox(
              width: size < dotSize ? AppSpacing.xxs / 2 : AppSpacing.xxs,
            ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < lives ? AppColors.sage500 : AppColors.sage100,
            ),
          ),
        ],
      ],
    ),
  );
}

/// A bar that empties with the clock (PP6), read out as [label].
class StreakClockBar extends StatelessWidget {
  const StreakClockBar({
    super.key,
    required this.secondsLeft,
    required this.label,
    this.total = StreakRunRules.secondsPerQuestion,
  });

  final int secondsLeft;
  final String label;

  /// The seconds on a full clock.
  final int total;

  /// The bar's height (PP6: 10).
  static const height = 10.0;

  @override
  Widget build(BuildContext context) {
    final fraction = (secondsLeft / total).clamp(0.0, 1.0);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.xs),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: AppColors.grey50)),
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fraction,
                  child: const ColoredBox(color: AppColors.sage500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How an answer box looks.
enum StreakAnswerState { idle, correct, wrong, hidden }

/// An answer box: outlined, green when right, red when picked and wrong,
/// faded when 50/50 took it away. A null [onTap] (a racer watching) keeps
/// its look but takes no taps.
class StreakAnswerBox extends StatelessWidget {
  const StreakAnswerBox({
    super.key,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String text;
  final StreakAnswerState state;
  final VoidCallback? onTap;

  /// An answer box's height (PP6: 110).
  static const minHeight = 110.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fill, border) = switch (state) {
      StreakAnswerState.correct => (AppColors.sprout50, AppColors.sprout500),
      StreakAnswerState.wrong => (AppColors.ember50, AppColors.ember500),
      StreakAnswerState.hidden => (AppColors.grey50, AppColors.grey200),
      StreakAnswerState.idle => (AppColors.white, AppColors.grey300),
    };
    final hidden = state == StreakAnswerState.hidden;
    final enabled = !hidden && onTap != null;
    return Semantics(
      button: enabled,
      enabled: enabled,
      label: switch (state) {
        StreakAnswerState.correct => '$text, correct',
        StreakAnswerState.wrong => '$text, wrong',
        StreakAnswerState.hidden => '$text, removed',
        StreakAnswerState.idle => text,
      },
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.grey50,
          child: Container(
            constraints: const BoxConstraints(minHeight: minHeight),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.b2.copyWith(
                color: hidden ? colors.textDisabled : colors.textPrimary,
                fontWeight: state == StreakAnswerState.idle || hidden
                    ? null
                    : FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A question's answer boxes, two to a row (PP6).
class StreakAnswerGrid extends StatelessWidget {
  const StreakAnswerGrid({
    super.key,
    required this.options,
    required this.stateOf,
    required this.onAnswer,
  });

  final List<String> options;
  final StreakAnswerState Function(int option) stateOf;

  /// Null while the answers take no taps.
  final ValueChanged<int>? onAnswer;

  @override
  Widget build(BuildContext context) {
    final onAnswer = this.onAnswer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var row = 0; row < options.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = row; i < row + 2; i++) ...[
                if (i > row) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: i < options.length
                      ? StreakAnswerBox(
                          text: options[i],
                          state: stateOf(i),
                          onTap: onAnswer == null ? null : () => onAnswer(i),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// A result over its label on Grey-50 (PP7 "Score", "Best combo", "XP").
class StreakTile extends StatelessWidget {
  const StreakTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xxs / 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The question in its outlined box (PP6), read as a heading; code in the
/// [question] (D-50) shows compact under it ([QuestionCode]).
class StreakQuestionCard extends StatelessWidget {
  const StreakQuestionCard({super.key, required this.prompt, this.question});

  final String prompt;

  /// The question, for its code; null shows none.
  final Question? question;

  @override
  Widget build(BuildContext context) {
    final question = this.question;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              prompt,
              style: AppTypography.s1.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
          if (question != null && QuestionCode.has(question)) ...[
            const SizedBox(height: AppSpacing.sm),
            QuestionCode(question: question, compact: true),
          ],
        ],
      ),
    );
  }
}

/// "Combo x3" in white on Sage-500 (PP6), shown from a combo of 2.
class StreakComboBadge extends StatelessWidget {
  const StreakComboBadge({super.key, required this.combo});

  final int combo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xxs,
    ),
    decoration: BoxDecoration(
      color: AppColors.sage500,
      borderRadius: BorderRadius.circular(AppRadii.md),
    ),
    child: Text(
      'Combo x$combo',
      style: AppTypography.b4.copyWith(
        color: AppColors.onFill,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// A missed question's answer, what the player answered and why (PP7),
/// from the results.
abstract final class StreakMissedSheet {
  static const yourAnswerTitle = 'Your answer';
  static const noAnswer = 'None, time ran out';
  static const answerTitle = 'Answer';
  static const explanationTitle = 'Why';
}

/// Opens [miss]'s question with what the player answered, the answer and
/// the explanation, in a sheet titled by its topic.
void showStreakMissedSheet(BuildContext context, MissedQuestion miss) =>
    showAppSheet<void>(
      context,
      builder: (context) {
        final colors = context.colors;
        final q = miss.question;
        return AppSheet(
          title: q.topic ?? q.prompt,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  q.prompt,
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  StreakMissedSheet.yourAnswerTitle,
                  style: AppTypography.c2.copyWith(color: colors.textSecondary),
                ),
                Text(
                  miss.given ?? StreakMissedSheet.noAnswer,
                  style: AppTypography.b2.copyWith(color: AppColors.ember700),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  StreakMissedSheet.answerTitle,
                  style: AppTypography.c2.copyWith(color: colors.textSecondary),
                ),
                Text(
                  q.options[q.correctIndex],
                  style: AppTypography.b2.copyWith(color: colors.textPrimary),
                ),
                if (q.explanation != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    StreakMissedSheet.explanationTitle,
                    style: AppTypography.c2.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Text(
                    q.explanation!,
                    style: AppTypography.b3.copyWith(color: colors.textPrimary),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
