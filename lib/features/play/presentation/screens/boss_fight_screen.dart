import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../application/boss_fight_controller.dart';
import '../../application/boss_fight_round.dart';
import '../widgets/boss_fight_arena.dart';
import '../widgets/question_typed_answer.dart';
import '../widgets/quiz_pill.dart';

/// Boss Fight (`/play/boss-fight/:quizId`), ClassMeet's own game mode
/// (D-31; no Figma frame), from the quiz setup in the Boss Fight mode.
///
/// The arena shows the player's fighter and the boss with their hearts.
/// Below it the boss asks a question of the quiz in its current mode (the
/// pill names it): a tap on an option answers a multiple choice or true or
/// false round, "Attack" sends a typed one. A right answer: the fighter
/// hits the boss, and the boss switches the next questions to another mode.
/// A wrong one: the boss hits back, shows the right answer, and keeps the
/// mode. "Continue" moves on; when a side is out of hearts the results
/// show the rights, the mistakes, the modes faced and the missed questions,
/// with "Fight again" and "Done".
class BossFightScreen extends ConsumerWidget {
  const BossFightScreen({super.key, required this.quizId});

  final String quizId;

  static const title = 'Boss Fight';
  static const closeLabel = 'Leave fight';
  static const attackLabel = 'Attack';
  static const continueLabel = 'Continue';
  static const resultsLabel = 'See results';
  static const pickHint = 'Pick the right answer to attack.';
  static const claimHeading = 'Is this the answer?';
  static const hitTitle = 'Direct hit!';
  static const missTitle = 'The boss hits back!';
  static const wonTitle = 'Boss defeated!';
  static const wonMessage =
      'You kept up with every mode the boss threw at you.';
  static const lostTitle = 'The boss won this round';
  static const lostMessage = 'Review the answers below and fight again.';
  static const rightsLabel = 'Right answers';
  static const mistakesLabel = 'Mistakes';
  static const modesLabel = 'Modes faced';
  static const missedHeading = 'Review your mistakes';
  static const againLabel = 'Fight again';
  static const doneLabel = 'Done';
  static const noQuestionsTitle = 'No questions to fight with';
  static const noQuestionsMessage =
      'This quiz has no questions yet. Pick another quiz.';

  static const attackKey = ValueKey('boss-fight-attack');
  static const continueKey = ValueKey('boss-fight-continue');
  static const modeKey = ValueKey('boss-fight-mode');

  /// The key of option [i] of the round on screen.
  static Key optionKey(int i) => ValueKey('boss-fight-option-$i');

  /// What follows a hit: the boss's new mode, or the end.
  static String hitMessageOf(BossFightState fight) {
    if (fight.isFinalBlow) return 'That was the final blow.';
    if (fight.modeChanged) {
      return 'The boss switched the next questions to ${fight.mode.label}.';
    }
    return 'The boss keeps ${fight.mode.label}.';
  }

  /// What follows a miss: the right answer, and the mode that stays.
  static String missMessageOf(BossFightState fight) {
    final answer = 'Correct answer: ${fight.round!.correctText}.';
    if (fight.isFinalBlow) return answer;
    return '$answer The mode stays ${fight.mode.label}.';
  }

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = bossFightControllerProvider(quizId);
    final view = ref.watch(provider);
    final fight = view.value;
    final controller = ref.read(provider.notifier);
    final colors = context.colors;

    final Widget body;
    if (fight != null && fight.isEmpty) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: noQuestionsTitle,
            message: noQuestionsMessage,
          ),
        ),
      );
    } else if (fight != null && fight.finished) {
      body = _Results(
        fight: fight,
        onAgain: controller.restart,
        onDone: () => _close(context),
      );
    } else if (fight != null) {
      body = _Fight(fight: fight, controller: controller);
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _close(context),
                    tooltip: closeLabel,
                    icon: Icon(AppIcons.x, color: colors.textSecondary),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  // Balances the close button, so the title stays centred.
                  const SizedBox(width: kMinInteractiveDimension),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// The attacker of the arena's last strike.
BossFightAttacker _attackerOf(BossFightState fight) =>
    fight.phase == BossFightPhase.bossHit || fight.phase == BossFightPhase.lost
    ? BossFightAttacker.boss
    : BossFightAttacker.player;

/// A fight in progress: the arena, the round and what happened.
class _Fight extends StatelessWidget {
  const _Fight({required this.fight, required this.controller});

  final BossFightState fight;
  final BossFightController controller;

  @override
  Widget build(BuildContext context) {
    final round = fight.round!;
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
                BossFightArena(
                  playerHearts: fight.playerHearts,
                  bossHearts: fight.bossHearts,
                  strikes: fight.strikes,
                  attacker: _attackerOf(fight),
                  phase: fight.phase,
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: QuizPill(
                    key: BossFightScreen.modeKey,
                    label: round.mode.label,
                    icon: AppIcons.shuffle,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _Prompt(round: round),
                const SizedBox(height: AppSpacing.md),
                if (round.isTyped)
                  QuestionTypedAnswer(
                    // A new box, empty, for each round.
                    key: ObjectKey(round),
                    enabled: fight.canAnswer,
                    onChanged: controller.type,
                    onSubmitted: controller.submit,
                  )
                else
                  _Options(fight: fight, onAnswer: controller.answer),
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
          child: fight.answered
              ? _Outcome(fight: fight, onContinue: controller.next)
              : round.isTyped
              ? AppButton(
                  key: BossFightScreen.attackKey,
                  label: BossFightScreen.attackLabel,
                  leadingIcon: AppIcons.swords,
                  expand: true,
                  onPressed: fight.canSubmit ? controller.submit : null,
                )
              : Text(
                  BossFightScreen.pickHint,
                  textAlign: TextAlign.center,
                  style: AppTypography.c1.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
        ),
      ],
    );
  }
}

/// The question: its prompt, and on a true or false round the answer to
/// judge, on a fill-in round the answer with hidden letters.
class _Prompt extends StatelessWidget {
  const _Prompt({required this.round});

  final BossFightRound round;

  /// Space between the letters of a fill-in pattern, so each blank reads
  /// as one.
  static const _patternSpacing = 3.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final claim = round.claim;
    final pattern = round.pattern;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              round.question.prompt,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
          ),
          if (claim != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              BossFightScreen.claimHeading,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.sage50,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Text(
                claim,
                style: AppTypography.b1.copyWith(color: AppColors.sage900),
              ),
            ),
          ],
          if (pattern != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              label:
                  'Hint: ${pattern.length} characters, '
                  '${pattern.replaceAll(BossFightRounds.blank, ' blank ')}',
              excludeSemantics: true,
              child: Text(
                pattern,
                style: AppTypography.h5.copyWith(
                  color: AppColors.sage700,
                  letterSpacing: _patternSpacing,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The options of a picked round; after the answer the right one is green
/// and a wrong pick is marked.
class _Options extends StatelessWidget {
  const _Options({required this.fight, required this.onAnswer});

  final BossFightState fight;
  final ValueChanged<int> onAnswer;

  AppAnswerOptionState _stateOf(int i) {
    final round = fight.round!;
    if (!fight.answered) return AppAnswerOptionState.idle;
    if (i == round.correctIndex) {
      return i == fight.picked
          ? AppAnswerOptionState.correct
          : AppAnswerOptionState.revealed;
    }
    if (i == fight.picked) return AppAnswerOptionState.wrong;
    return AppAnswerOptionState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final options = fight.round!.options;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          AppAnswerOption(
            key: BossFightScreen.optionKey(i),
            label: options[i],
            state: _stateOf(i),
            onTap: fight.canAnswer ? () => onAnswer(i) : null,
          ),
        ],
      ],
    );
  }
}

/// What the last answer did, and "Continue" (or "See results").
class _Outcome extends StatelessWidget {
  const _Outcome({required this.fight, required this.onContinue});

  final BossFightState fight;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final hit = fight.phase == BossFightPhase.playerHit;
    final (fill, ink) = hit
        ? (AppColors.sprout50, AppColors.sprout900)
        : (AppColors.ember50, AppColors.ember700);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hit ? BossFightScreen.hitTitle : BossFightScreen.missTitle,
                  style: AppTypography.b2.copyWith(color: ink),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  hit
                      ? BossFightScreen.hitMessageOf(fight)
                      : BossFightScreen.missMessageOf(fight),
                  style: AppTypography.c1.copyWith(color: AppColors.grey900),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          key: BossFightScreen.continueKey,
          label: fight.isFinalBlow
              ? BossFightScreen.resultsLabel
              : BossFightScreen.continueLabel,
          expand: true,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

/// The end of a fight: who won, the tallies, the missed questions.
class _Results extends StatelessWidget {
  const _Results({
    required this.fight,
    required this.onAgain,
    required this.onDone,
  });

  final BossFightState fight;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final won = fight.phase == BossFightPhase.won;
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
                BossFightArena(
                  playerHearts: fight.playerHearts,
                  bossHearts: fight.bossHearts,
                  strikes: fight.strikes,
                  attacker: null,
                  phase: fight.phase,
                ),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    won ? BossFightScreen.wonTitle : BossFightScreen.lostTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.h3.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  won
                      ? BossFightScreen.wonMessage
                      : BossFightScreen.lostMessage,
                  textAlign: TextAlign.center,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Tally(
                          label: BossFightScreen.rightsLabel,
                          value: fight.rights,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _Tally(
                          label: BossFightScreen.mistakesLabel,
                          value: fight.missed.length,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _Tally(
                          label: BossFightScreen.modesLabel,
                          value: fight.modesFaced.length,
                        ),
                      ),
                    ],
                  ),
                ),
                if (fight.missed.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    header: true,
                    child: Text(
                      BossFightScreen.missedHeading,
                      style: AppTypography.s2.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  for (final round in fight.missed) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _Missed(round: round),
                  ],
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
              Expanded(
                child: AppButton(
                  label: BossFightScreen.doneLabel,
                  style: AppButtonStyle.outline,
                  expand: true,
                  onPressed: onDone,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: BossFightScreen.againLabel,
                  expand: true,
                  onPressed: onAgain,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A number and its label on Sage-50.
class _Tally extends StatelessWidget {
  const _Tally({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.sage50,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: AppTypography.h5.copyWith(color: AppColors.sage900),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.c1.copyWith(color: AppColors.grey600),
            ),
          ],
        ),
      ),
    );
  }
}

/// A missed question: its prompt, the mode it came in, and the answer.
class _Missed extends StatelessWidget {
  const _Missed({required this.round});

  final BossFightRound round;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              round.question.prompt,
              style: AppTypography.b3.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '${round.mode.label} · Answer: ${round.answer}',
              style: AppTypography.c1.copyWith(
                color: colors.textSecondaryAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
