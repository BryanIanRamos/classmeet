import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../application/missed_answer.dart';
import '../../application/semester_rush_controller.dart';
import 'hint_fade.dart';
import 'question_typed_answer.dart';
import 'round_prompt.dart';
import 'rush_board.dart';
import 'rush_copy.dart';
import 'rush_panels.dart';
import 'your_answer.dart';

/// A Semester Rush question (D-34): what it is for and what a right answer
/// does, the timer, the question, and the choices or the answer box. Once
/// answered: right or wrong, the answer and its explanation, how everyone
/// else did, and "Continue".
class RushQuestionView extends StatelessWidget {
  const RushQuestionView({
    super.key,
    required this.state,
    required this.onAnswer,
    required this.onType,
    required this.onSubmit,
    required this.onNotes,
    required this.onContinue,
  });

  final RushState state;
  final ValueChanged<int> onAnswer;
  final ValueChanged<String> onType;
  final VoidCallback onSubmit;
  final VoidCallback onNotes;
  final VoidCallback onContinue;

  static const timerKey = ValueKey('rush-timer');
  static const notesKey = ValueKey('rush-notes');
  static const submitKey = ValueKey('rush-submit');
  static const continueKey = ValueKey('rush-continue');
  static const outcomeKey = ValueKey('rush-outcome');

  /// The seconds the others have left to answer (online).
  static const othersClockKey = ValueKey('rush-others-clock');
  static Key optionKey(int i) => ValueKey('rush-option-$i');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ask = state.ask!;
    final round = ask.round;
    final answering = state.phase == RushPhase.answering;
    final seconds = state.secondsLeft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  RushCopy.askHeading(state),
                  style: AppTypography.b2.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            if (answering && seconds != null) ...[
              const SizedBox(width: AppSpacing.sm),
              RushClock(key: timerKey, seconds: seconds),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          RushCopy.askStakes(state),
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        RoundPrompt(round: round),
        const SizedBox(height: AppSpacing.md),
        if (round.isTyped) ...[
          QuestionTypedAnswer(
            // A new box for each question.
            key: ValueKey((
              'rush-typed',
              round.question.id,
              ask.kind,
              ask.index,
            )),
            enabled: answering,
            onChanged: onType,
            onSubmitted: onSubmit,
          ),
          if (answering) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              key: submitKey,
              label: RushCopy.submitLabel,
              expand: true,
              onPressed: state.canSubmit ? onSubmit : null,
            ),
          ],
        ] else
          for (var i = 0; i < round.options.length; i++)
            // A Hint takes this option away: it fades out.
            HintFade(
              gone: round.removed.contains(i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppAnswerOption(
                  key: optionKey(i),
                  label: round.options[i],
                  state: _stateOf(i),
                  onTap: answering ? () => onAnswer(i) : null,
                ),
              ),
            ),
        if (state.canUseNotes) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            key: notesKey,
            label: RushCopy.notesLabel,
            leadingIcon: AppIcons.notebookPen,
            style: AppButtonStyle.outline,
            expand: true,
            onPressed: onNotes,
          ),
        ],
        if (state.phase == RushPhase.revealed) ...[
          const SizedBox(height: AppSpacing.sm),
          _Outcome(state: state),
          if (state.others.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _Others(state: state),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            key: continueKey,
            label: _continueLabel,
            expand: true,
            onPressed: state.allIn ? onContinue : null,
          ),
        ],
      ],
    );
  }

  /// "Continue", "Continue · 5 s" online, or whom the match still waits
  /// for (the button waits too).
  String get _continueLabel {
    if (!state.allIn) {
      return RushCopy.waitingFor(state.match, [
        for (final MapEntry(:key, :value) in state.others.entries)
          if (value == null) key,
      ]);
    }
    final seconds = state.stepSecondsLeft;
    return seconds == null
        ? RushCopy.continueLabel
        : RushCopy.goesOnIn(RushCopy.continueLabel, seconds);
  }

  AppAnswerOptionState _stateOf(int i) {
    final round = state.ask!.round;
    if (state.phase != RushPhase.revealed) return AppAnswerOptionState.idle;
    if (i == round.correctIndex) {
      return i == state.picked
          ? AppAnswerOptionState.correct
          : AppAnswerOptionState.revealed;
    }
    if (i == state.picked) return AppAnswerOptionState.wrong;
    return AppAnswerOptionState.idle;
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({required this.state});

  final RushState state;

  @override
  Widget build(BuildContext context) {
    final right = state.right ?? false;
    final round = state.ask!.round;
    final explanation = round.question.explanation;
    return AppAlert(
      key: RushQuestionView.outcomeKey,
      title: right
          ? RushCopy.right
          : state.timedOut
          ? RushCopy.timeUp
          : RushCopy.wrong,
      message: [
        if (!right && !state.timedOut)
          YourAnswer.lineOf(
            givenOf(round, picked: state.picked, typed: state.typed),
          ),
        RushCopy.answerIs(round.correctText),
        if (explanation != null && explanation.isNotEmpty) explanation,
      ].join('\n'),
      tone: right ? AppAlertTone.success : AppAlertTone.error,
      icon: right ? AppIcons.circleCheck : AppIcons.circleX,
    );
  }
}

/// How the other players did on the same question.
class _Others extends StatelessWidget {
  const _Others({required this.state});

  final RushState state;

  static const _markSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final m = state.match;
    final seconds = state.secondsLeft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                RushCopy.othersHeading,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ),
            if (!state.allIn && seconds != null)
              RushClock(key: RushQuestionView.othersClockKey, seconds: seconds),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        for (final MapEntry(key: id, value: right) in state.others.entries)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Row(
                children: [
                  RushToken(match: m, id: id),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      RushCopy.who(m, id),
                      style: AppTypography.b3.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    switch (right) {
                      null => AppIcons.hourglass,
                      true => AppIcons.circleCheck,
                      false => AppIcons.circleX,
                    },
                    size: _markSize,
                    color: switch (right) {
                      null => colors.iconGrey,
                      true => AppColors.sprout500,
                      false => AppColors.ember500,
                    },
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    switch (right) {
                      null => RushCopy.stillAnswering,
                      true => RushCopy.gotIt,
                      false => RushCopy.missedIt,
                    },
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
