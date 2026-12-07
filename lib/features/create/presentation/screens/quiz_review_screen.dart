import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../application/quiz_review_controller.dart';
import '../widgets/generated_question_card.dart';

/// "Review questions" (v2 PP5, `/create/quiz/review/:quizId`): the quiz
/// "Generating quiz" (117) just made, before "Quiz setup complete!" (118),
/// as INC-49 places it.
///
/// Under the bar, "10 questions" and one card per question (its format, the
/// prompt, the source), then "Regenerate" and "Save quiz" side by side,
/// pinned at the bottom. Save quiz opens 118 in this page's place (the quiz
/// is saved when it is made). Regenerate drops the quiz and goes back to
/// step 2 (115) for another; a failure says so and the button works again.
/// Back returns to the preview (116) and keeps the quiz.
///
/// PP5 reads "20 questions · tap to edit", but editing a question is not
/// designed (GAP-57): the count alone, and the cards do not open. Its
/// "Enumeration" card has no format of its own in the app (INC-83).
class QuizReviewScreen extends ConsumerWidget {
  const QuizReviewScreen({super.key, required this.quizId});

  final String quizId;

  static const title = 'Review questions';
  static const regenerateLabel = 'Regenerate';
  static const saveLabel = 'Save quiz';

  /// A quiz without questions. Provisional.
  static const emptyTitle = 'No questions yet';
  static const emptyMessage = 'Regenerate to make the questions again.';

  /// Regenerate failed. Provisional.
  static const discardFailedTitle = "Couldn't start over";
  static const discardFailedMessage =
      'This quiz is still saved. Check your connection and try again.';

  /// "10 questions".
  static String countOf(int questions) => countNoun(questions, 'question');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.studyQuizzes);
    }
  }

  Future<void> _regenerate(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final gone = await ref
        .read(quizReviewControllerProvider(quizId).notifier)
        .discard();
    if (gone) popBackTo(router, Routes.quizCustomize);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final view = ref.watch(quizReviewProvider(quizId));
    final review = ref.watch(quizReviewControllerProvider(quizId));

    final List<Widget> children;
    if (view.value case (:final questions, quiz: _)) {
      children = [
        Text(
          countOf(questions.length),
          style: AppTypography.c2.copyWith(
            color: AppColors.grey500,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (questions.isEmpty)
          const EmptyState(title: emptyTitle, message: emptyMessage),
        for (final question in questions)
          GeneratedQuestionCard(question: question),
      ];
    } else if (view.hasError && !view.isLoading) {
      children = [
        ErrorState(onRetry: () => ref.invalidate(quizReviewProvider(quizId))),
      ];
    } else {
      children = const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }
    final loaded = view.hasValue;

    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppNavbarTop(title: title, onBack: () => _back(context)),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              itemCount: children.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => children[i],
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (review.failed) ...[
                    const AppAlert(
                      tone: AppAlertTone.error,
                      title: discardFailedTitle,
                      message: discardFailedMessage,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: regenerateLabel,
                          style: AppButtonStyle.outline,
                          expand: true,
                          onPressed: loaded && !review.discarding
                              ? () => _regenerate(context, ref)
                              : null,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppButton(
                          label: saveLabel,
                          expand: true,
                          onPressed: loaded && !review.discarding
                              ? () => context.pushReplacement(
                                  Routes.quizReady(quizId),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
