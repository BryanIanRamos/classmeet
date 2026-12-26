import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../../../data/models/mistake.dart';
import '../../../../data/models/quiz.dart';
import '../../application/mistake_detail_provider.dart';
import '../../application/mistake_practice_starter.dart';
import '../widgets/mistake_row.dart';
import '../widgets/question_code.dart';

/// One missed question of the Mistake Bank (GAP-32,
/// `/play/mistakes/question/:questionId`, no frame), opened from its row.
///
/// A status page: a Talon card with the class and how often it was missed
/// ("ITE13 · MISSED 3 TIMES") over the question (Sprout and "Mastered" once
/// it is), a row for how close it is to mastered, then the answer: every
/// choice of a multiple-choice question with the right one in Sprout, or
/// the right answer alone, and the explanation and source when the bank
/// kept them. A question kept without its answer says so.
///
/// "Practice {class} mistakes" starts mistake practice on that class's due
/// questions, as the bank's button does. Loading shows a loader; a failed
/// load an [ErrorState] whose retry loads again.
class MistakeQuestionScreen extends ConsumerWidget {
  const MistakeQuestionScreen({super.key, required this.questionId});

  final String questionId;

  static const title = 'Missed question';
  static const masteryTitle = 'Mastery';
  static const answerTitle = 'Answer';
  static const whyTitle = 'Why';
  static const sourceTitle = 'From';
  static const noAnswerTitle = 'No answer saved';
  static const noAnswerMessage =
      "This question was kept without its answer, so it can't be practised.";

  /// "1 of 2 right in a row", or "Mastered: 2 right in a row".
  static String masteryOf(MistakeEntry entry) => entry.isMastered
      ? 'Mastered: ${MistakeEntry.masteryStreak} right in a row'
      : '${entry.correctStreak} of ${MistakeEntry.masteryStreak} right in a '
            'row to master it';

  /// "Practice ITE13 mistakes".
  static String practiceLabelOf(String classCode) =>
      'Practice $classCode mistakes';

  /// The right answer of [question], or null when it has none.
  static String? answerOf(Question question) {
    final i = question.correctIndex;
    return i >= 0 && i < question.options.length ? question.options[i] : null;
  }

  static Key optionKeyOf(int index) => ValueKey('mistake-option-$index');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.mistakeBank);
    }
  }

  Future<void> _practice(
    BuildContext context,
    WidgetRef ref,
    String classCode,
  ) async {
    final attemptId = await ref
        .read(mistakePracticeStarterProvider.notifier)
        .start(classCode: classCode);
    if (attemptId == null || !context.mounted) return;
    unawaited(context.push<void>(Routes.question(attemptId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(mistakeDetailProvider(questionId));
    final start = ref.watch(mistakePracticeStarterProvider);
    final value = detail.value;
    if (value == null) {
      return StatusScaffold(
        title: title,
        onBack: () => _back(context),
        card: const AppStatusCard(
          eyebrow: 'MISTAKE BANK',
          title: title,
          icon: AppIcons.bookOpen,
          tone: AppStatusTone.talon,
        ),
        children: [
          if (detail.hasError && !detail.isLoading)
            ErrorState(
              onRetry: () => ref.invalidate(mistakeDetailProvider(questionId)),
            )
          else
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: AppLoader()),
            ),
        ],
      );
    }
    final entry = value.entry;
    final question = value.question;
    final answer = question == null ? null : answerOf(question);
    final explanation = question?.explanation;
    final source = question?.sourceLabel;
    final showChoices =
        question != null &&
        question.type == QuestionType.multipleChoice &&
        question.options.length > 1;
    return StatusScaffold(
      title: title,
      onBack: () => _back(context),
      card: AppStatusCard(
        eyebrow: MistakeRow.metaLabel(entry).toUpperCase(),
        title: entry.prompt,
        icon: entry.isMastered ? AppIcons.circleCheck : AppIcons.bookOpen,
        tone: entry.isMastered ? AppStatusTone.sprout : AppStatusTone.talon,
      ),
      primaryLabel: practiceLabelOf(entry.classCode),
      onPrimary: start == MistakePracticeStart.starting
          ? null
          : () => _practice(context, ref, entry.classCode),
      children: [
        // The code the question asks about (D-50), under its prompt card.
        if (question != null && QuestionCode.has(question))
          QuestionCode(question: question),
        AppInfoRow(title: masteryTitle, caption: masteryOf(entry)),
        if (question == null || answer == null)
          const AppAlert(
            title: noAnswerTitle,
            message: noAnswerMessage,
            tone: AppAlertTone.info,
          )
        else ...[
          const _GroupTitle(answerTitle),
          if (showChoices)
            for (final (i, option) in question.options.indexed)
              _Choice(
                key: optionKeyOf(i),
                label: option,
                right: i == question.correctIndex,
              )
          else
            _Choice(key: optionKeyOf(0), label: answer, right: true),
          if (explanation != null)
            AppInfoRow(title: whyTitle, caption: explanation),
          if (source != null) AppInfoRow(title: sourceTitle, caption: source),
        ],
        if (start == MistakePracticeStart.failed)
          const AppAlert(
            title: MistakePracticeStarter.failureTitle,
            message: MistakePracticeStarter.failureMessage,
            tone: AppAlertTone.error,
          )
        else if (start == MistakePracticeStart.nothingToPractise)
          const AppAlert(
            title: MistakePracticeStarter.nothingTitle,
            message: MistakePracticeStarter.nothingMessage,
            tone: AppAlertTone.info,
          ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Text(
      text,
      style: AppTypography.s1.copyWith(color: context.colors.textPrimary),
    ),
  );
}

/// A choice of the question: Grey-50, or Sprout-50 with a Sprout-500 border
/// and check for the right one; radius 16, padding 12.
class _Choice extends StatelessWidget {
  const _Choice({super.key, required this.label, required this.right});

  final String label;
  final bool right;

  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: right ? 'Right answer' : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: right ? AppColors.sprout50 : AppColors.grey50,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          border: right ? Border.all(color: AppColors.sprout500) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: (right ? AppTypography.b3Bold : AppTypography.b3)
                      .copyWith(color: colors.textPrimary),
                ),
              ),
              if (right) ...[
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  AppIcons.circleCheck,
                  size: _iconSize,
                  color: AppColors.sprout500,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
