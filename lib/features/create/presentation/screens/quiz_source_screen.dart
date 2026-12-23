import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/step_scaffold.dart';
import '../../../profile/application/profile_providers.dart';
import '../../application/quiz_draft_controller.dart';
import '../widgets/quiz_cost_card.dart';
import '../widgets/quiz_option_card.dart';

/// Create quiz, step 1 of 3 (frame 114): pick the reviewer the quiz is made
/// from. The first one is chosen until another is picked.
///
/// The reviewers come from [quizSourcesProvider]: a loader while they load,
/// an [ErrorState] that reloads them if that fails, and with none an
/// [EmptyState] that leads to Add reviewer (provisional, GAP-21). Continue
/// needs a reviewer. "Estimated cost" shows what the quiz costs and the talon
/// balance (hidden while the wallet loads or fails); it is pinned above
/// Continue, so a long list does not push it off the screen (114 draws it
/// between the two).
class QuizSourceScreen extends ConsumerWidget {
  const QuizSourceScreen({super.key});

  static const steps = 3;

  /// Gap between the options (spec 114: gap 16).
  static const _gap = AppSpacing.md;

  Future<void> _addReviewer(BuildContext context, WidgetRef ref) async {
    await context.push<Object?>(Routes.addReviewer);
    if (context.mounted) ref.invalidate(quizSourcesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sources = ref.watch(quizSourcesProvider);
    final draft = ref.watch(quizDraftProvider);
    final talons = ref.watch(walletProvider).value?.talons;
    final list = sources.value ?? const <QuizSource>[];
    final selected = draft.sourceIn(list);

    final Widget body;
    if (sources.hasError && !sources.isLoading) {
      body = ErrorState(onRetry: () => ref.invalidate(quizSourcesProvider));
    } else if (!sources.hasValue) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
    } else if (list.isEmpty) {
      body = EmptyState(
        title: 'No reviewers yet',
        message: 'Add a reviewer to make a quiz from it.',
        actionLabel: 'Add reviewer',
        onAction: () => _addReviewer(context, ref),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, source) in list.indexed) ...[
            if (index > 0) const SizedBox(height: _gap),
            QuizOptionCard(
              key: ValueKey('quiz-source-${source.id}'),
              label: source.title,
              selected: source.id == selected?.id,
              onTap: () =>
                  ref.read(quizDraftProvider.notifier).selectSource(source.id),
            ),
          ],
        ],
      );
    }

    return StepScaffold(
      look: StepScaffoldLook.wizard,
      ctaLayout: StepCtaLayout.inline,
      title: 'Create quiz',
      step: 1,
      totalSteps: steps,
      heading: 'Source material',
      subheading: 'Choose the material you want to use',
      onBack: () => Navigator.maybePop(context),
      footerTop: list.isEmpty
          ? null
          : QuizEstimatedCostCard(cost: quizTalonCost, available: talons),
      primaryLabel: 'Continue',
      onPrimary: selected == null
          ? null
          : () => context.push(Routes.quizCustomize),
      child: body,
    );
  }
}
