import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/celebration_hero.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/quiz.dart';
import '../../../play/application/generated_quiz_starter.dart';
import '../../application/quiz_draft_controller.dart';
import '../../application/quiz_generation_controller.dart';

/// "Quiz setup complete!" (frame 118): the new quiz [quizId] in three facts,
/// "Take quiz now" and "Create another quiz".
///
/// The wizard is done, so leaving it never goes back into its steps: "Take
/// quiz now" starts the quiz as a generated run (v2: QS1, no setup) and
/// rebuilds the stack as Study, "Your quizzes" (CS5) and the run, so "Exit
/// quiz" lands on CS5; "Create another quiz" rebuilds it as Study with a new
/// wizard on it, and the system back goes to Study. While the run starts the
/// button waits; a failed start shows a notice over the buttons (provisional
/// copy), and the button tries again. The quiz comes from [createdQuizProvider]: a loader
/// while it loads, an [ErrorState] if that fails (or the id is unknown).
///
/// The design's line ("... is ready for the next generation step in this
/// prototype.") is the prototype's; the app says "... is ready to practice."
class QuizReadyScreen extends ConsumerWidget {
  const QuizReadyScreen({super.key, required this.quizId});

  final String quizId;

  /// Where Ollie stands in the art (spec 118, "Group 63").
  static const _owlOffset = Offset(120, 55);

  /// Side inset of the buttons: the page's 16 and the frame's 12.
  static const _buttonInset = AppSpacing.md + AppSpacing.sm;

  /// "Your 10-question mixed quiz is ready to practice."
  static String messageOf(Quiz quiz) =>
      'Your ${quiz.questionCount}-question '
      '${quiz.difficulty.label.toLowerCase()} quiz is ready to practice.';

  /// "Take quiz now" (v2): the new quiz starts as a generated run (QS1) over
  /// "Your quizzes" (CS5), where its "Exit quiz" leads.
  Future<void> _take(BuildContext context, WidgetRef ref) async {
    final attemptId = await ref
        .read(generatedQuizStarterProvider.notifier)
        .start(quizId);
    if (attemptId == null || !context.mounted) return;
    final router = GoRouter.of(context)..go(Routes.studyQuizzes);
    unawaited(router.push(Routes.question(attemptId)));
  }

  void _another(BuildContext context, WidgetRef ref) {
    // The steps under this screen still hold the draft when the new wizard
    // opens, in the same frame, so it would not start over by itself.
    ref.invalidate(quizDraftProvider);
    final router = GoRouter.of(context)..go(Routes.study);
    unawaited(router.push(Routes.quizSource));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(createdQuizProvider(quizId));
    final Widget body;
    if (quiz.hasError && !quiz.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(
            onRetry: () => ref.invalidate(createdQuizProvider(quizId)),
          ),
        ),
      );
    } else if (quiz.value case final value?) {
      body = _content(context, ref, value);
    } else {
      body = const Center(child: AppLoader());
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.study);
      },
      child: Scaffold(backgroundColor: AppColors.plume50, body: body),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, Quiz quiz) {
    final colors = context.colors;
    final start = ref.watch(generatedQuizStarterProvider);
    final insets = MediaQuery.paddingOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The art is white up to the top of the screen.
        ColoredBox(
          color: colors.surfaceWhite,
          child: SizedBox(height: insets.top),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CelebrationHero(
                  owl: AppImages.createReadyOwl,
                  owlOffset: _owlOffset,
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Column(
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'Quiz setup complete!',
                                textAlign: TextAlign.center,
                                style: AppTypography.s1.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              messageOf(quiz),
                              textAlign: TextAlign.center,
                              style: AppTypography.b3.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: _Facts(quiz: quiz),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            _buttonInset,
            AppSpacing.sm,
            _buttonInset,
            AppSpacing.sm + AppSpacing.md + insets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (start.failed) ...[
                const AppAlert(
                  tone: AppAlertTone.error,
                  title: GeneratedQuizStarter.failureTitle,
                  message: GeneratedQuizStarter.failureMessage,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              AppButton(
                label: 'Take quiz now',
                expand: true,
                onPressed: start.starting ? null : () => _take(context, ref),
              ),
              const SizedBox(height: AppSpacing.xs),
              _WhiteButton(
                label: 'Create another quiz',
                onPressed: () => _another(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The neutral outline button on white (the page is Plume-50).
class _WhiteButton extends StatelessWidget {
  const _WhiteButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surfaceWhite,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.xxl)),
      ),
      child: AppButton(
        label: label,
        style: AppButtonStyle.outline,
        tone: AppButtonTone.neutral,
        expand: true,
        onPressed: onPressed,
      ),
    );
  }
}

/// The three facts of the quiz (frame 118, "Frame 1151"): "10 Questions",
/// "Mixed difficulty" and "AI-Generated", an icon over each, split by
/// Plume-300 lines in a Plume-300 outline (radius 16, padding 16).
class _Facts extends StatelessWidget {
  const _Facts({required this.quiz});

  final Quiz quiz;

  static const _iconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final facts = [
      (AppIcons.clipboardCheck, countNoun(quiz.questionCount, 'Question')),
      (
        AppIcons.chartNoAxesColumnIncreasing,
        '${quiz.difficulty.label} difficulty',
      ),
      if (quiz.isAiGenerated) (AppIcons.sparkles, 'AI-Generated'),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
        border: Border.all(color: AppColors.plume300),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (icon, label)) in facts.indexed)
              Expanded(
                child: Container(
                  decoration: index == facts.length - 1
                      ? null
                      : const BoxDecoration(
                          border: Border(
                            right: BorderSide(color: AppColors.plume300),
                          ),
                        ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxs,
                  ),
                  child: Column(
                    children: [
                      Icon(icon, size: _iconSize, color: colors.iconAccent),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTypography.c3Bold.copyWith(
                          color: colors.textAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
