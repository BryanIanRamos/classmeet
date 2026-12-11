import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_item.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../data/models/create.dart';
import '../../../../data/models/quiz.dart';
import '../../../friends/application/sharing_providers.dart';
import '../../../friends/presentation/widgets/share_quiz_sheet.dart';
import '../../application/play_providers.dart';
import '../../application/quiz_setup_controller.dart';
import '../widgets/quiz_mode_row.dart';
import '../widgets/quiz_pill.dart';

/// Quiz setup (frame 123): the quiz, the game mode, three game settings and
/// "Start playing".
///
/// Starting makes a new attempt and replaces this screen with its first
/// question (124), so Back from the run goes to where the setup was opened.
/// Quiz Battle has no run yet (GAP-15): it opens its coming-soon page. The
/// note about chapters belongs to Reviewer Quest, so it shows with that mode
/// only. A quiz the student made has insights and share actions in the
/// bar ("Quiz insights", CF16; "Share quiz", CF14). A quiz that fails to load (or an unknown id) shows an [ErrorState];
/// a failed start a notice above the button (provisional, GAP-21).
///
/// The design titles the modes "Source material / Choose the material you
/// want to use", left over from 114; the app says "Game mode / Choose how you
/// want to play" (INC-25).
class QuizSetupScreen extends ConsumerWidget {
  const QuizSetupScreen({
    super.key,
    required this.quizId,
    this.mode = GameMode.standard,
  });

  final String quizId;

  /// The mode chosen at first.
  final GameMode mode;

  /// Space around the page and between its parts (spec 123, "Frame 1147").
  static const gap = AppSpacing.md;

  /// Inner inset of the modes and the button.
  static const _inset = AppSpacing.sm;

  static const modeHeading = 'Game mode';
  static const modeSubheading = 'Choose how you want to play';
  static const questNote =
      'Complete chapters and earn progress toward a boss challenge.';
  static const bossNote =
      'An adventure through this quiz: beat an enemy for each question '
      'type, then the boss. Their hearts follow the number of questions, '
      'and right answers charge your spells.';
  static const shareLabel = 'Share quiz';
  static const shareKey = ValueKey('quiz-setup-share');
  static const insightsLabel = 'Quiz insights';
  static const insightsKey = ValueKey('quiz-setup-insights');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    QuizSetupArgs args,
  ) async {
    final provider = quizSetupControllerProvider(args);
    if (!ref.read(provider).mode.isDesigned) {
      unawaited(context.push(Routes.quizBattle));
      return;
    }
    // Streak Run plays the quiz's questions itself (PP6), with no attempt.
    if (ref.read(provider).mode == GameMode.streakRun) {
      context.pushReplacement(Routes.streakRun(args.quizId));
      return;
    }
    // So does Boss Fight (D-31).
    if (ref.read(provider).mode == GameMode.bossFight) {
      context.pushReplacement(Routes.bossFight(args.quizId));
      return;
    }
    final attempt = await ref.read(provider.notifier).start();
    if (attempt == null || !context.mounted) return;
    context.pushReplacement(Routes.question(attempt.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(quizProvider(quizId));
    // Only the student's own quizzes have share settings (CF14).
    final canShare = ref.watch(shareSettingsProvider(quizId)).hasValue;
    final Widget body;
    if (quiz.hasError && !quiz.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: ErrorState(
            onRetry: () => ref.invalidate(quizProvider(quizId)),
          ),
        ),
      );
    } else if (quiz.value case final value?) {
      body = _content(context, ref, value);
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppNavbarTop(
              title: quiz.value?.title,
              onBack: () => _back(context),
              trailing: [
                if (canShare)
                  AppNavbarItem.icon(
                    key: insightsKey,
                    icon: AppIcons.chartNoAxesColumnIncreasing,
                    semanticLabel: insightsLabel,
                    onTap: () => context.push(Routes.quizInsights(quizId)),
                  ),
                if (canShare)
                  AppNavbarItem.icon(
                    key: shareKey,
                    icon: AppIcons.share2,
                    semanticLabel: shareLabel,
                    onTap: () => showShareQuizSheet(context, quizId),
                  ),
              ],
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, Quiz quiz) {
    final colors = context.colors;
    final args = (quizId: quizId, mode: mode);
    final setup = ref.watch(quizSetupControllerProvider(args));
    final controller = ref.read(quizSetupControllerProvider(args).notifier);
    final settings = setup.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(gap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _QuizCard(quiz: quiz),
                const SizedBox(height: gap),
                Padding(
                  padding: const EdgeInsets.all(_inset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          modeHeading,
                          style: AppTypography.s1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        modeSubheading,
                        style: AppTypography.b3.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: gap),
                      for (final mode in GameMode.values) ...[
                        if (mode != GameMode.values.first)
                          const SizedBox(height: AppSpacing.sm),
                        QuizModeRow(
                          key: ValueKey('mode-${mode.name}'),
                          mode: mode,
                          selected: mode == setup.mode,
                          onTap: () => controller.selectMode(mode),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: gap),
                Semantics(
                  header: true,
                  child: Text(
                    'Game settings',
                    style: AppTypography.b2.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(height: gap),
                AppToggleRow(
                  title: 'Ask before revealing answers',
                  caption: 'Try again before seeing the solution',
                  value: settings.askBeforeReveal,
                  onChanged: controller.setAskBeforeReveal,
                ),
                const SizedBox(height: gap),
                AppToggleRow(
                  title: 'Student comments',
                  caption: 'Show class discussion after answering',
                  value: settings.showComments,
                  onChanged: controller.setShowComments,
                ),
                const SizedBox(height: gap),
                AppToggleRow(
                  title: 'Timed practice',
                  caption: 'Add a timer to each question',
                  value: settings.timed,
                  onChanged: controller.setTimed,
                ),
                if (setup.mode == GameMode.reviewerQuest) ...[
                  const SizedBox(height: gap),
                  const _Note(text: questNote),
                ],
                if (setup.mode == GameMode.bossFight) ...[
                  const SizedBox(height: gap),
                  const _Note(text: bossNote),
                ],
                if (setup.failed) ...[
                  const SizedBox(height: gap),
                  const AppAlert(
                    title: "Couldn't start the quiz",
                    message: 'Please check your connection and try again.',
                    tone: AppAlertTone.error,
                    icon: AppIcons.circleX,
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            gap + _inset,
            _inset,
            gap + _inset,
            _inset + gap + MediaQuery.paddingOf(context).bottom,
          ),
          child: AppButton(
            label: 'Start playing',
            expand: true,
            onPressed: setup.starting ? null : () => _start(context, ref, args),
          ),
        ),
      ],
    );
  }
}

/// The quiz at the top (frame 123, "Frame 1149"): a Sage tile, the title,
/// "ITE13 · 20 items · Mixed difficulty" and a pill per question type, on
/// Sage-50 (radius 16, padding 16).
class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.quiz});

  final Quiz quiz;

  static const _tileSize = 40.0;
  static const _iconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final types = [
      for (final type in QuestionType.values)
        if (quiz.types.contains(type)) type,
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Row(
        children: [
          Container(
            width: _tileSize,
            height: _tileSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.xs)),
            ),
            child: Icon(
              AppIcons.clipboardCheck,
              size: _iconSize,
              color: colors.iconSecondaryAccent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quiz.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.s1.copyWith(color: colors.textPrimary),
                ),
                Text(
                  '${quiz.classCode} · ${countNoun(quiz.questionCount, 'item')}'
                  ' · ${quiz.difficulty.label} difficulty',
                  style: AppTypography.c1.copyWith(
                    color: colors.textSecondaryAccent,
                  ),
                ),
                if (types.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      for (final type in types) QuizPill(label: type.label),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The note under the settings (frame 123, "Frame 1173"): an info icon and C3
/// text on Sage-50 (radius 16, padding 12).
class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: const BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.info, size: _iconSize, color: AppColors.sage300),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.c3.copyWith(color: AppColors.sage900),
            ),
          ),
        ],
      ),
    );
  }
}
