import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/screen_background.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/quest.dart';
import '../../application/daily_quiz_controller.dart';
import '../../application/home_providers.dart';
import '../widgets/daily_quiz_answer_page.dart';
import '../widgets/daily_quiz_footer.dart';
import '../widgets/daily_quiz_question_view.dart';
import '../widgets/daily_quiz_reward_row.dart';

/// Daily General Knowledge Quiz (frame 15): five questions, one at a time.
///
/// A back bar, the reward strip ("Resets at midnight", "+5 talons", from the
/// daily quest; hidden while the quests are unavailable) and, on the doodle
/// background, the question with its options, scrolling, over a pinned
/// "Check answer" (disabled until an option is picked; radios + Check, as
/// in 15, INC-46). Checking opens the answer page ([DailyQuizAnswerPage],
/// AH5): the right answer and its explanation, then "Continue to Question
/// N".
///
/// Checking the last answer also records the quiz: the first time today it
/// earns the quest's talons, later it says they were already earned (the
/// talons are for finishing, not for the score). Its answer page (AH7)
/// reports that, and "Back to quests" leaves. Back anywhere just leaves the
/// quiz, and the progress with it.
///
/// Loading shows a loader; a failed load an [ErrorState] whose retry loads
/// the quiz again; an empty quiz an [EmptyState] (provisional copy, GAP-21).
class DailyQuizScreen extends ConsumerWidget {
  const DailyQuizScreen({super.key});

  /// Checks the pick; on the last question the quiz is then recorded. The
  /// controller finishes its work even when the screen is gone by then.
  static void _check(WidgetRef ref) {
    final controller = ref.read(dailyQuizControllerProvider.notifier)..check();
    final quiz = ref.read(dailyQuizControllerProvider).value;
    if (quiz != null && quiz.checked && quiz.isLast) {
      unawaited(controller.finish());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(dailyQuizControllerProvider);
    final controller = ref.read(dailyQuizControllerProvider.notifier);
    void leave() => Navigator.maybePop(context);

    if (quiz.value case final state? when state.checked && !quiz.isLoading) {
      return DailyQuizAnswerPage(
        state: state,
        onBack: leave,
        onContinue: controller.next,
        onRetry: () => unawaited(controller.finish()),
        onDone: leave,
      );
    }

    final quests = ref.watch(questsProvider).value ?? const <Quest>[];
    final daily = quests.where((q) => q.kind == QuestKind.daily).firstOrNull;
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppNavbarTop(
                  title: 'Daily General Knowledge Quiz',
                  onBack: leave,
                ),
                if (daily != null)
                  DailyQuizRewardRow(
                    rewardStudyPoints: daily.rewardStudyPoints,
                    resets: daily.resetsAt != null,
                  ),
              ],
            ),
          ),
          Expanded(child: ScreenBackground(child: _body(ref, quiz))),
        ],
      ),
    );
  }

  Widget _body(WidgetRef ref, AsyncValue<DailyQuizState> quiz) {
    if (quiz.hasError && !quiz.isLoading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(
            onRetry: () => ref.invalidate(dailyQuizControllerProvider),
          ),
        ),
      );
    }
    if (!quiz.hasValue || quiz.isLoading) {
      return const Center(child: AppLoader());
    }
    final state = quiz.requireValue;
    if (!state.hasQuestions) {
      return const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: EmptyState(
            title: 'No quiz today',
            message: 'Check back tomorrow for a new set of questions.',
          ),
        ),
      );
    }
    final controller = ref.read(dailyQuizControllerProvider.notifier);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            // A new scroll view per question starts it at the top.
            key: ValueKey(state.index),
            // The page's 12, and the design's 24 spacer before the button.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.xl,
            ),
            child: DailyQuizQuestionView(
              question: state.question,
              number: state.number,
              total: state.questions.length,
              selected: state.selected,
              onSelect: controller.select,
            ),
          ),
        ),
        DailyQuizFooter(
          label: checkLabel,
          onPressed: state.canCheck ? () => _check(ref) : null,
        ),
      ],
    );
  }

  static const checkLabel = 'Check answer';
}
