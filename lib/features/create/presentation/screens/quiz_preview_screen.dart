import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/step_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../../profile/application/profile_providers.dart';
import '../../application/quiz_draft_controller.dart';
import '../widgets/quiz_cost_card.dart';
import '../widgets/quiz_summary_table.dart';
import 'quiz_source_screen.dart';

/// Create quiz, step 3 of 3 (frame 116): the choices and the total cost.
/// Continue starts making the quiz (117); "Edit setup" goes back to step 2.
///
/// With fewer talons than the quiz costs, Continue is off and a notice leads
/// to Talon credits (provisional, GAP-20); while the balance is unknown
/// Continue works and the repository decides. The wizard can be opened here
/// directly (a deep link): the first reviewer is used, and a failed or empty
/// reviewer list shows its state with Continue off.
class QuizPreviewScreen extends ConsumerWidget {
  const QuizPreviewScreen({super.key});

  void _edit(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.pushReplacement(Routes.quizCustomize);
    }
  }

  static String _onOff(bool on) => on ? 'On' : 'Off';

  /// The rows of the table, in the design's order.
  static List<(String, String)> rowsOf(QuizSource source, QuizSetup setup) => [
    ('Source', source.title),
    ('Quiz title', setup.title),
    ('Questions', '${setup.questionCount}'),
    ('Difficulty', setup.difficulty.label),
    (
      'Type',
      [
        for (final type in QuestionType.values)
          if (setup.questionTypes.contains(type)) type.label,
      ].join(', '),
    ),
    ('Explanations', _onOff(setup.showExplanations)),
    ('Shuffle', _onOff(setup.shuffle)),
  ];

  Future<void> _getTalons(BuildContext context, WidgetRef ref) async {
    await context.push<Object?>(Routes.talonCredits);
    if (context.mounted) ref.invalidate(walletProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sources = ref.watch(quizSourcesProvider);
    final draft = ref.watch(quizDraftProvider);
    final talons = ref.watch(walletProvider).value?.talons;
    final source = draft.sourceIn(sources.value ?? const []);
    final short = talons != null && talons < quizTalonCost;

    final Widget body;
    if (sources.hasError && !sources.isLoading) {
      body = ErrorState(onRetry: () => ref.invalidate(quizSourcesProvider));
    } else if (!sources.hasValue) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
    } else if (source == null) {
      body = const EmptyState(
        title: 'No reviewers yet',
        message: 'Add a reviewer to make a quiz from it.',
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuizSummaryTable(rows: rowsOf(source, draft.resolve(source))),
          if (short) ...[
            const SizedBox(height: AppSpacing.md),
            AppAlert(
              title: 'Not enough talons',
              message:
                  'This quiz costs ${countNoun(quizTalonCost, 'talon')} and '
                  'you have $talons. Earn more to make it.',
              tone: AppAlertTone.warning,
              icon: AppIcons.info,
              actionLabel: 'Earn talons',
              onAction: () => _getTalons(context, ref),
            ),
          ],
        ],
      );
    }

    return StepScaffold(
      look: StepScaffoldLook.wizard,
      ctaLayout: StepCtaLayout.inline,
      title: 'Preview',
      step: QuizSourceScreen.steps,
      totalSteps: QuizSourceScreen.steps,
      heading: 'Ready to generate?',
      subheading: 'Review your quiz settings before using talon credits.',
      onBack: () => Navigator.maybePop(context),
      footerTop: QuizTotalCostCard(cost: quizTalonCost),
      primaryLabel: 'Continue',
      onPrimary: source == null || short
          ? null
          : () => context.push(Routes.quizGenerating),
      secondary: AppButton(
        label: 'Edit setup',
        style: AppButtonStyle.outline,
        tone: AppButtonTone.neutral,
        expand: true,
        onPressed: () => _edit(context),
      ),
      child: body,
    );
  }
}
