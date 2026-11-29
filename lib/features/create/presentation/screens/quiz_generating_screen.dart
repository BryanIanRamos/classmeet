import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_illustration.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../application/quiz_draft_controller.dart';
import '../../application/quiz_generation_controller.dart';
import '../widgets/quiz_generation_card.dart';
import '../widgets/quiz_generation_steps.dart';

/// Generating quiz (frame 117): starts making the quiz of the wizard's draft
/// when it opens, shows the stages, and moves on to "Quiz setup complete!"
/// (118) once it is saved.
///
/// There is no back button in the design. The system back leaves the screen;
/// the quiz is made in the background then (it is paid for already). A
/// failure shows a notice with "Try again" and "Back to preview"
/// (provisional, GAP-21). Opened directly without a reviewer to use, it shows
/// an [ErrorState].
class QuizGeneratingScreen extends ConsumerStatefulWidget {
  const QuizGeneratingScreen({super.key});

  /// Height of the art (spec 117, "Frame 1265").
  static const artHeight = 160.0;

  /// Space above the art (spec 117, "Spacer").
  static const _topSpacer = 38.0;

  @override
  ConsumerState<QuizGeneratingScreen> createState() =>
      _QuizGeneratingScreenState();
}

class _QuizGeneratingScreenState extends ConsumerState<QuizGeneratingScreen> {
  /// What is being made; null until the reviewers are there.
  QuizSource? _source;

  /// There is nothing to make a quiz from, or the reviewers did not load.
  bool _unavailable = false;

  /// The quiz is made and the next screen is on its way.
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    // After the first frame: starting changes a provider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_begin());
    });
  }

  Future<void> _begin() async {
    setState(() => _unavailable = false);
    QuizSource? source;
    try {
      final sources = await ref.read(quizSourcesProvider.future);
      if (!mounted) return;
      source = ref.read(quizDraftProvider).sourceIn(sources);
    } on Object {
      if (!mounted) return;
    }
    setState(() {
      _source = source;
      _unavailable = source == null;
    });
    if (source != null) _start(source);
  }

  void _start(QuizSource source) {
    final setup = ref.read(quizDraftProvider).resolve(source);
    ref.read(quizGenerationProvider.notifier).start(setup);
  }

  Future<void> _reload() async {
    ref.invalidate(quizSourcesProvider);
    await _begin();
  }

  void _backToPreview() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.pushReplacement(Routes.quizPreview);
    }
  }

  void _onGeneration(QuizGenerationState? previous, QuizGenerationState next) {
    final quizId = next.quizId;
    if (quizId == null || _leaving) return;
    _leaving = true;
    context.pushReplacement(Routes.quizReady(quizId));
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the reviewers and the draft while the quiz is made.
    ref.watch(quizSourcesProvider);
    final draft = ref.watch(quizDraftProvider);
    ref.listen(quizGenerationProvider, _onGeneration);
    final generation = ref.watch(quizGenerationProvider);
    final source = _source;

    final Widget body;
    if (_unavailable) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ErrorState(onRetry: _reload),
        ),
      );
    } else if (source == null) {
      body = const Center(child: AppLoader());
    } else {
      body = _Progress(
        source: source,
        draft: draft,
        generation: generation,
        onRetry: () => _start(source),
        onBack: _backToPreview,
      );
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(child: body),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.source,
    required this.draft,
    required this.generation,
    required this.onRetry,
    required this.onBack,
  });

  final QuizSource source;
  final QuizDraft draft;
  final QuizGenerationState generation;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: QuizGeneratingScreen._topSpacer + AppSpacing.xs,
          ),
          const Center(
            // Provisional: the frame's own art (create_generating) arrives
            // with the manual exports (1.8).
            child: AppIllustration(
              AppImages.createReadyOwl,
              height: QuizGeneratingScreen.artHeight,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              children: [
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    'Making learning easier...',
                    textAlign: TextAlign.center,
                    style: AppTypography.s1.copyWith(color: AppColors.sage700),
                  ),
                ),
                Text(
                  "We're turning your study material into questions to help "
                  'you practice.',
                  textAlign: TextAlign.center,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          QuizGenerationCard(
            title: source.title,
            classLine: source.classLine,
            setup: draft.setup,
            progress: generation.job?.fraction ?? 0,
          ),
          const SizedBox(height: AppSpacing.xs),
          if (generation.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: AppAlert(
                title: "Couldn't make your quiz",
                message:
                    'You may not have enough talons, or the connection '
                    'dropped. Please try again.',
                tone: AppAlertTone.error,
                icon: AppIcons.circleX,
                actionLabel: 'Try again',
                onAction: onRetry,
                secondaryActionLabel: 'Back to preview',
                onSecondaryAction: onBack,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: QuizGenerationSteps(
                stage: generation.stage,
                materialTitle: source.title,
              ),
            ),
        ],
      ),
    );
  }
}
