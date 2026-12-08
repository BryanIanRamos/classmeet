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
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/quiz.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/streak_run_controller.dart';

/// Streak Run (v2 PP6, `/play/streak-run/:quizId`), from the quiz setup in
/// the Streak Run mode, and its results (PP7) on the same page.
///
/// The run: lives as dots, "Combo x3", the XP so far, a bar that empties
/// with the clock, "9 seconds left · 7 of 20", the question and four
/// answer boxes, and the 50/50, +10 sec and Skip power-ups (10 run points
/// each, once a run). An answer shows right or wrong for a moment, then the
/// next question comes; a wrong answer or the clock running out costs a
/// life and the combo. The close button (not drawn, INC-101) leaves.
///
/// The results: "Run complete" (or "Out of lives"), the score, best combo
/// and XP, the XP turned into study points and the best score to beat, the
/// missed questions (each opens its explanation), "Play again" and "Review
/// missed" (the Mistake bank, 127).
class StreakRunScreen extends ConsumerStatefulWidget {
  const StreakRunScreen({super.key, required this.quizId});

  final String quizId;

  static const closeLabel = 'Quit run';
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
  static const answerTitle = 'Answer';
  static const explanationTitle = 'Why';

  /// How long an answer shows before the next question.
  static const feedbackDelay = Duration(milliseconds: 700);

  /// A life dot (PP6: 22).
  static const lifeSize = 22.0;

  /// The clock bar's height (PP6: 10).
  static const barHeight = 10.0;

  /// An answer box's height (PP6: 110).
  static const answerHeight = 110.0;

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

class _StreakRunScreenState extends ConsumerState<StreakRunScreen> {
  Timer? _clock;
  Timer? _advance;

  StreakRunController get _controller =>
      ref.read(streakRunControllerProvider(widget.quizId).notifier);

  @override
  void initState() {
    super.initState();
    if (ref.read(streakRunClockProvider)) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        _controller.tick();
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

  void _showMissed(Question q) => showAppSheet<void>(
    context,
    builder: (context) {
      final colors = context.colors;
      return AppSheet(
        title: StreakRunScreen.missedTitleOf(q),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                q.prompt,
                style: AppTypography.s2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                StreakRunScreen.answerTitle,
                style: AppTypography.c2.copyWith(color: colors.textSecondary),
              ),
              Text(
                q.options[q.correctIndex],
                style: AppTypography.b2.copyWith(color: colors.textPrimary),
              ),
              if (q.explanation != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  StreakRunScreen.explanationTitle,
                  style: AppTypography.c2.copyWith(color: colors.textSecondary),
                ),
                Text(
                  q.explanation!,
                  style: AppTypography.b3.copyWith(color: colors.textPrimary),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final provider = streakRunControllerProvider(widget.quizId);
    ref.listen(provider, (before, after) {
      final was = before?.value;
      final now = after.value;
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

    return Scaffold(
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
                  onPressed: _close,
                  tooltip: StreakRunScreen.closeLabel,
                  icon: Icon(AppIcons.x, color: colors.textSecondary),
                ),
              ),
            ),
            Expanded(child: body),
          ],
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
    const total = StreakRunRules.secondsPerQuestion;
    final fraction = (run.secondsLeft / total).clamp(0.0, 1.0);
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
                    Semantics(
                      label: '${countNoun(run.lives, 'life', 'lives')} left',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          for (var i = 0; i < StreakRunRules.lives; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.xxs),
                            Container(
                              width: StreakRunScreen.lifeSize,
                              height: StreakRunScreen.lifeSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < run.lives
                                    ? AppColors.sage500
                                    : AppColors.sage100,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: run.combo >= 2
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.sage500,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.md,
                                  ),
                                ),
                                child: Text(
                                  'Combo x${run.combo}',
                                  style: AppTypography.b4.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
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
                Semantics(
                  label: StreakRunScreen.clockLineOf(run),
                  excludeSemantics: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                    child: SizedBox(
                      height: StreakRunScreen.barHeight,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: AppColors.grey50),
                          ),
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: fraction,
                              child: const ColoredBox(color: AppColors.sage500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.grey300),
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      q.prompt,
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (var row = 0; row < q.options.length; row += 2) ...[
                  if (row > 0) const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (var i = row; i < row + 2; i++) ...[
                        if (i > row) const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: i < q.options.length
                              ? _Answer(
                                  text: q.options[i],
                                  state: _stateOf(i),
                                  onTap: () => onAnswer(i),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ],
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

  _AnswerState _stateOf(int i) {
    if (run.hidden.contains(i)) return _AnswerState.hidden;
    if (!run.answered) return _AnswerState.idle;
    if (i == run.question.correctIndex) return _AnswerState.correct;
    if (i == run.picked) return _AnswerState.wrong;
    return _AnswerState.idle;
  }
}

enum _AnswerState { idle, correct, wrong, hidden }

/// An answer box: outlined, green when right, red when picked and wrong,
/// faded when 50/50 took it away.
class _Answer extends StatelessWidget {
  const _Answer({required this.text, required this.state, required this.onTap});

  final String text;
  final _AnswerState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fill, border) = switch (state) {
      _AnswerState.correct => (AppColors.sprout50, AppColors.sprout500),
      _AnswerState.wrong => (AppColors.ember50, AppColors.ember500),
      _AnswerState.hidden => (AppColors.grey50, AppColors.grey200),
      _AnswerState.idle => (AppColors.white, AppColors.grey300),
    };
    final hidden = state == _AnswerState.hidden;
    return Semantics(
      button: !hidden,
      enabled: !hidden,
      label: switch (state) {
        _AnswerState.correct => '$text, correct',
        _AnswerState.wrong => '$text, wrong',
        _AnswerState.hidden => '$text, removed',
        _AnswerState.idle => text,
      },
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: hidden ? null : onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.grey50,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: StreakRunScreen.answerHeight,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.b2.copyWith(
                color: hidden ? colors.textDisabled : colors.textPrimary,
                fontWeight: state == _AnswerState.idle || hidden
                    ? null
                    : FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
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
  final ValueChanged<Question> onMissed;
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
                    child: _Tile(
                      value: StreakRunScreen.grouped(run.score),
                      label: StreakRunScreen.scoreLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _Tile(
                      value: 'x${run.bestCombo}',
                      label: StreakRunScreen.comboLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _Tile(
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
              for (final q in missed)
                PlanRow(
                  icon: AppIcons.bookOpen,
                  title: StreakRunScreen.missedTitleOf(q),
                  subtitle: StreakRunScreen.missedLine,
                  onTap: () => onMissed(q),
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

/// A result over its label on Grey-50 (PP7 "Score", "Best combo", "XP").
class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xxs / 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
