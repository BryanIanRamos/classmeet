import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/learning_progress.dart';
import '../../application/planner_providers.dart';
import '../widgets/topic_mastery_bar.dart';

/// A subject's topic mastery (v2 AP10, `/home/progress/mastery/:subjectId`):
/// from "View all" on AP9's topics (INC-88: the subject AP9 shows).
///
/// The bar reads "ITE 13 mastery"; every topic with its score
/// ([TopicMasteryBar], large); "Your best study mode" when there is one;
/// and, pinned, "Review weak topics" (→ CS4 "Your reviewers", as the
/// prototype) and "Fight the chapter boss" (→ Play: no boss fight is
/// designed, GAP-64).
///
/// The lo-fi kit maps to tokens (INC-92): the card an AppCard (Grey-50,
/// Grey-300, radius 16, padding 16), its label B4 semibold Grey-500
/// (drawn 13/600), the mode S1 (17/700), the basis C1; buttons Large filled
/// and outline (48; drawn 50 and 53); content padded 20/16, 16 apart.
class TopicMasteryScreen extends ConsumerWidget {
  const TopicMasteryScreen({super.key, required this.subjectId});

  final String subjectId;

  static const bestModeLabel = 'Your best study mode';
  static const reviewLabel = 'Review weak topics';
  static const bossLabel = 'Fight the chapter boss';

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = AppSpacing.md;
  static const _cardGap = 10.0;

  /// "ITE 13 mastery".
  static String titleOf(SubjectMastery mastery) => '${mastery.title} mastery';

  /// "Visual mind maps: +18% quiz scores".
  static String modeLineOf(StudyModeInsight mode) =>
      '${mode.mode}: +${(mode.gain * 100).round()}% quiz scores';

  /// "Based on your last 12 quizzes".
  static String basisOf(StudyModeInsight mode) =>
      'Based on your last ${mode.quizzes} quizzes';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.learningProgress);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final provider = subjectMasteryProvider(subjectId);
    final view = ref.watch(provider);
    final mastery = view.value;

    final Widget body;
    if (mastery != null) {
      body = _topics(context, mastery);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: _padding,
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(
              title: mastery == null ? '' : titleOf(mastery),
              onBack: () => _back(context),
            ),
            Expanded(child: body),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _padding.left,
                0,
                _padding.right,
                _padding.bottom + bottomInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: reviewLabel,
                    expand: true,
                    onPressed: () => context.push(Routes.studyTool('reviewer')),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: bossLabel,
                    style: AppButtonStyle.outline,
                    expand: true,
                    onPressed: () => context.go(Routes.play),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topics(BuildContext context, SubjectMastery mastery) {
    final colors = context.colors;
    final mode = mastery.bestMode;
    final blocks = <Widget>[
      for (final topic in mastery.topics)
        TopicMasteryBar(topic: topic, size: TopicMasteryBarSize.large),
      if (mode != null)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                bestModeLabel,
                style: AppTypography.b4.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: _cardGap),
              Text(
                modeLineOf(mode),
                style: AppTypography.s1.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: _cardGap),
              Text(
                basisOf(mode),
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
    ];
    return ListView(
      padding: _padding,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          block,
        ],
      ],
    );
  }
}
