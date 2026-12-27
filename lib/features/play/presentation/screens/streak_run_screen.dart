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
import '../../../../core/widgets/display/app_illustration.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/quiz.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/missed_answer.dart';
import '../../application/streak_run_controller.dart';
import '../widgets/game_sound_hooks.dart';
import '../widgets/leave_game_sheet.dart';
import '../widgets/streak_run_parts.dart';
import '../widgets/streak_sounds.dart';

/// Streak Run (v2 PP6, `/play/streak-run/:quizId`), from the quiz setup in
/// the Streak Run mode, and its results (PP7) on the same page.
///
/// The run: lives as dots, "Combo x3", the XP so far, a bar that empties
/// with the clock, "9 seconds left · 7 of 20", the question and four
/// answer boxes, and the 50/50, +10 sec and Skip power-ups (10 run points
/// each, once a run). An answer shows right or wrong for a moment, then the
/// next question comes; a wrong answer or the clock running out costs a
/// life and the combo. The close button (not drawn, INC-101) or Back asks
/// "Quit the run?" first (the clock waits meanwhile); quitting drops the
/// run, its XP and its study points.
///
/// The results: "Run complete" (or "Out of lives"), the score, best combo
/// and XP, the XP turned into study points and the best score to beat, the
/// missed questions (each opens its explanation), "Play again" and "Review
/// missed" (the Mistake bank, 127).
class StreakRunScreen extends ConsumerStatefulWidget {
  const StreakRunScreen({super.key, required this.quizId});

  final String quizId;

  static const closeLabel = 'Quit run';
  static const leaveTitle = 'Quit the run?';
  static const leaveBody =
      "Your score so far won't count, and you won't get XP or study points "
      'for it.';
  static const quitLabel = 'Quit';
  static const completeTitle = 'Run complete';
  static const outOfLivesTitle = 'Out of lives';
  static const scoreLabel = 'Score';
  static const comboLabel = 'Best combo';
  static const xpLabel = 'XP';
  static const playAgainLabel = 'Play again';
  static const reviewLabel = 'Review missed';
  static const missedLine = 'Tap to see the explanation';
  static const noMissed = 'You missed nothing. Clean run!';
  static const saveFailed =
      "Couldn't save this run. Your points weren't added.";
  static const noQuestionsTitle = 'No questions to play';
  static const noQuestionsMessage =
      'This quiz has no questions yet. Pick another quiz.';
  static const answerTitle = StreakMissedSheet.answerTitle;
  static const explanationTitle = StreakMissedSheet.explanationTitle;

  /// How long an answer shows before the next question.
  static const feedbackDelay = Duration(milliseconds: 700);

  /// The picture box on the results (PP7: 160).
  static const pictureHeight = 160.0;

  /// "9 seconds left · 7 of 20".
  static String clockLineOf(StreakRunState run) =>
      '${countNoun(run.secondsLeft, 'second')} left · '
      '${run.index + 1} of ${run.questions.length}';

  /// "1,240".
  static String grouped(int value) {
    final digits = value.abs().toString();
    final out = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  /// "124 XP converted to 12 study points".
  static String convertedOf(StreakRunState run) =>
      '${run.xp} XP converted to ${countNoun(run.studyPoints, 'study point')}';

  /// "Daily goal: beat your best score (1,180)", or the news of a new best.
  static String goalOf(StreakRunState run) {
    if (run.score > run.previousBest && run.previousBest > 0) {
      return 'New best score! You beat ${grouped(run.previousBest)}.';
    }
    if (run.previousBest == 0) return 'Daily goal: set your first best score';
    return 'Daily goal: beat your best score (${grouped(run.previousBest)})';
  }

  /// A missed question's row title: its topic, or the question.
  static String missedTitleOf(Question q) => q.topic ?? q.prompt;

  @override
  ConsumerState<StreakRunScreen> createState() => _StreakRunScreenState();
}

class _StreakRunScreenState extends ConsumerState<StreakRunScreen>
    with GameSoundHooks {
  Timer? _clock;
  Timer? _advance;

  /// "Quit the run?" is open: the clock waits.
  bool _asking = false;

  StreakRunController get _controller =>
      ref.read(streakRunControllerProvider(widget.quizId).notifier);

  @override
  void initState() {
    super.initState();
    loadSounds(StreakSounds.all);
    if (ref.read(streakRunClockProvider)) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_asking) _controller.tick();
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  /// A run that is still on asks before it is left.
  bool _asksToLeave(StreakRunState? run) =>
      run != null && !run.finished && run.questions.isNotEmpty;

  Future<void> _leave() async {
    if (_asking) return;
    final run = ref.read(streakRunControllerProvider(widget.quizId)).value;
    if (_asksToLeave(run)) {
      _asking = true;
      final leave = await showLeaveGameSheet(
        context,
        title: StreakRunScreen.leaveTitle,
        body: StreakRunScreen.leaveBody,
        leaveLabel: StreakRunScreen.quitLabel,
      );
      _asking = false;
      if (!leave || !mounted) return;
    }
    _close();
  }

  void _showMissed(MissedQuestion miss) => showStreakMissedSheet(context, miss);

  @override
  Widget build(BuildContext context) {
    final provider = streakRunControllerProvider(widget.quizId);
    keepSounds();
    ref.listen(provider, (before, after) {
      final was = before?.value;
      final now = after.value;
      playCues(StreakSounds.runCues(was, now));
      if (now == null || now.finished) return;
      final newAnswer =
          now.answered &&
          (was == null || !was.answered || was.index != now.index);
      if (newAnswer) {
        _advance?.cancel();
        _advance = Timer(StreakRunScreen.feedbackDelay, _controller.next);
      }
    });
    final view = ref.watch(provider);
    final run = view.value;
    final colors = context.colors;

    final Widget body;
    if (run != null && run.questions.isEmpty) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: StreakRunScreen.noQuestionsTitle,
            message: StreakRunScreen.noQuestionsMessage,
          ),
        ),
      );
    } else if (run != null && run.finished) {
      body = _Results(
        run: run,
        onMissed: _showMissed,
        onPlayAgain: _controller.restart,
        onReview: () => context.push(Routes.mistakeBank),
      );
    } else if (run != null) {
      body = _Run(
        run: run,
        onAnswer: _controller.answer,
        onPower: _controller.use,
      );
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return PopScope(
      canPop: !_asksToLeave(run),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        backgroundColor: colors.surfaceWhite,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xs),
                  child: IconButton(
                    onPressed: () => unawaited(_leave()),
                    tooltip: StreakRunScreen.closeLabel,
                    icon: Icon(AppIcons.x, color: colors.textSecondary),
                  ),
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// The run (PP6).
class _Run extends StatelessWidget {
  const _Run({
    required this.run,
    required this.onAnswer,
    required this.onPower,
  });

  final StreakRunState run;
  final ValueChanged<int> onAnswer;
  final ValueChanged<StreakPower> onPower;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final q = run.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    StreakLives(lives: run.lives),
                    Expanded(
                      child: Center(
                        child: run.combo >= 2
                            ? StreakComboBadge(combo: run.combo)
                            : const SizedBox.shrink(),
                      ),
                    ),
                    Text(
                      '${run.xp} XP',
                      style: AppTypography.s2.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                StreakClockBar(
                  secondsLeft: run.secondsLeft,
                  label: StreakRunScreen.clockLineOf(run),
                ),
                const SizedBox(height: AppSpacing.md),
                ExcludeSemantics(
                  child: Text(
                    StreakRunScreen.clockLineOf(run),
                    style: AppTypography.b3.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                StreakQuestionCard(prompt: q.prompt, question: q),
                const SizedBox(height: AppSpacing.md),
                StreakAnswerGrid(
                  options: q.options,
                  stateOf: _stateOf,
                  onAnswer: onAnswer,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              for (final power in StreakPower.values) ...[
                if (power != StreakPower.values.first)
                  const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Power(
                    power: power,
                    onTap: run.canUse(power) ? () => onPower(power) : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  StreakAnswerState _stateOf(int i) {
    if (run.hidden.contains(i)) return StreakAnswerState.hidden;
    if (!run.answered) return StreakAnswerState.idle;
    if (i == run.question.correctIndex) return StreakAnswerState.correct;
    if (i == run.picked) return StreakAnswerState.wrong;
    return StreakAnswerState.idle;
  }
}

/// A power-up box: its name over "10 pts"; greyed when it cannot be used.
class _Power extends StatelessWidget {
  const _Power({required this.power, required this.onTap});

  final StreakPower power;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null;
    const cost = '${StreakRunRules.powerCost} pts';
    return Semantics(
      button: true,
      enabled: enabled,
      label: '${power.label}, $cost',
      excludeSemantics: true,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          side: const BorderSide(color: AppColors.grey300),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.grey50,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                Text(
                  power.label,
                  style: AppTypography.b4.copyWith(
                    color: enabled ? colors.textPrimary : colors.textDisabled,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  cost,
                  style: AppTypography.c1.copyWith(
                    color: enabled ? colors.textSecondary : colors.textDisabled,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The results (PP7).
class _Results extends StatelessWidget {
  const _Results({
    required this.run,
    required this.onMissed,
    required this.onPlayAgain,
    required this.onReview,
  });

  final StreakRunState run;
  final ValueChanged<MissedQuestion> onMissed;
  final VoidCallback onPlayAgain;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final missed = run.missed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              Semantics(
                header: true,
                child: Text(
                  run.outOfLives
                      ? StreakRunScreen.outOfLivesTitle
                      : StreakRunScreen.completeTitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.h5.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                height: StreakRunScreen.pictureHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: const AppIllustration(AppImages.playModeStreakRun),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: StreakTile(
                      value: StreakRunScreen.grouped(run.score),
                      label: StreakRunScreen.scoreLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StreakTile(
                      value: 'x${run.bestCombo}',
                      label: StreakRunScreen.comboLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StreakTile(
                      value: '+${run.xp}',
                      label: StreakRunScreen.xpLabel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (run.saveFailed)
                const AppAlert(
                  title: StreakRunScreen.saveFailed,
                  tone: AppAlertTone.error,
                )
              else
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.talon50,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.grey300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        StreakRunScreen.convertedOf(run),
                        style: AppTypography.b4.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        StreakRunScreen.goalOf(run),
                        style: AppTypography.b3.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              SectionHeader(title: 'Missed (${missed.length})'),
              const SizedBox(height: AppSpacing.xs),
              if (missed.isEmpty)
                Text(
                  StreakRunScreen.noMissed,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              for (final miss in missed)
                PlanRow(
                  icon: AppIcons.bookOpen,
                  title: StreakRunScreen.missedTitleOf(miss.question),
                  subtitle: StreakRunScreen.missedLine,
                  onTap: () => onMissed(miss),
                ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: StreakRunScreen.playAgainLabel,
                expand: true,
                onPressed: onPlayAgain,
              ),
              if (missed.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: StreakRunScreen.reviewLabel,
                  style: AppButtonStyle.outline,
                  expand: true,
                  onPressed: onReview,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
