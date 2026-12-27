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
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/battle_cards.dart';
import '../../application/boss_fight_controller.dart';
import '../../application/game_guides.dart';
import '../../application/missed_answer.dart';
import '../../application/play_intro_controller.dart';
import '../../application/power_cards.dart';
import '../../application/quiz_battle_controller.dart';
import '../../application/streak_run_controller.dart';
import '../widgets/battle_card_parts.dart';
import '../widgets/boss_fight_arena.dart';
import '../widgets/frost_overlay.dart';
import '../widgets/game_sound_hooks.dart';
import '../widgets/hint_fade.dart';
import '../widgets/leave_game_sheet.dart';
import '../widgets/play_intro_layer.dart';
import '../widgets/question_typed_answer.dart';
import '../widgets/quiz_battle_sounds.dart';
import '../widgets/quiz_pill.dart';
import '../widgets/round_prompt.dart';
import '../widgets/streak_run_parts.dart';
import '../widgets/your_answer.dart';
import 'streak_run_screen.dart';

/// A Quiz Battle (D-37, `/play/quiz-battle/:code`; no Figma frame, built
/// from the Boss Fight's parts, INC-110), from a battle room once its host
/// starts: a Boss Fight against a friend, with cards (D-40, INC-112).
///
/// On top, the path of card stops and questions ([BattlePath]); under it
/// the arena with the user and the friend and both sides' hearts, then
/// both sides' points, cards and effects ([BattleSides]).
///
/// A round: "Round 3 · 12 seconds left", the round's type and question,
/// and its options or a box to type in ("Frozen" while a Freeze holds the
/// answer). After the user's answer "Waiting for Ara"; once both are in,
/// what happened ("You were faster!", "Ara was faster", "Nobody got it
/// right"), what the hit did (a Shield, a Reverse, a Power strike), the
/// points both earned, the hit in the arena, and after a moment the next
/// round or stop.
///
/// A card stop ([BattleStopPanel]): the offers with their prices, the hand
/// to pick a card to play, Ready; then both cards and what they did.
///
/// The results: "You won the battle!" (or Ara won, or a draw), both sides'
/// right answers, the hearts left and the XP turned into study points, the
/// missed questions, "Play again" (back to the room) and "Review missed".
/// Leaving during the battle asks first.
///
/// D-47: the how-to-play guide opens the first time (and from the ? in the
/// top bar); a stop's offers are cards, and each card not seen before pops
/// up in full when a stop deals it; the friend's played card pops up at the
/// reveal (in full the first time, as a strip after). The clock and the
/// move to the next round wait while the guide or a full card is up.
class QuizBattleScreen extends ConsumerStatefulWidget {
  const QuizBattleScreen({super.key, required this.code});

  final String code;

  static const title = 'Quiz Battle';
  static const closeLabel = 'Leave battle';
  static const guideLabel = 'How to play';
  static const guideKey = ValueKey('quiz-battle-guide');
  static const freeKicker = 'Free card';

  /// "4 points": what a card costs at a stop, above its name.
  static String priceKickerOf(int price) => countNoun(price, 'point');
  static const leaveTitle = 'Leave the battle?';
  static const leaveBody =
      "You'll lose the battle and won't get XP or study points for it.";
  static const playAgainLabel = 'Play again';
  static const rightAnswersLabel = 'Right answers';

  /// How long a revealed round, or a stop's cards, show before the next.
  static const revealDelay = Duration(milliseconds: 1500);
  static const stopRevealDelay = Duration(milliseconds: 2500);

  static const outcomeKey = ValueKey('quiz-battle-outcome');
  static const yourAnswerKey = ValueKey('quiz-battle-your-answer');
  static Key optionKey(int i) => ValueKey('quiz-battle-option-$i');

  /// "Round 3 · 12 seconds left".
  static String clockLineOf(QuizBattleState b) =>
      'Round ${b.roundNo} · ${countNoun(b.secondsLeft, 'second')} left';

  /// "Waiting for Ara".
  static String waitingOf(QuizBattleState b) =>
      'Waiting for ${b.rivalFirstName}';

  /// What the round did, in a few words.
  static String outcomeTitleOf(QuizBattleState b) {
    final both = b.myRight == true && b.rivalRight == true;
    return switch (b.outcome!) {
      BattleOutcome.youHit => both ? 'You were faster!' : 'You got it right!',
      BattleOutcome.rivalHit =>
        both
            ? '${b.rivalFirstName} was faster'
            : '${b.rivalFirstName} got it right',
      BattleOutcome.tie => 'Dead even',
      BattleOutcome.bothMissed => 'Nobody got it right',
    };
  }

  /// What the hit did, or the answer when nobody was hit.
  static String outcomeMessageOf(QuizBattleState b) {
    final hit = b.hit;
    if (hit != null) return battleHitLineOf(hit, b.rivalFirstName);
    return switch (b.outcome!) {
      BattleOutcome.tie =>
        'You both answered in ${countNoun(b.mySeconds ?? 0, 'second')}. '
            'Nobody is hit.',
      BattleOutcome.bothMissed => 'The answer was "${b.round!.correctText}".',
      BattleOutcome.youHit => '${b.rivalFirstName} loses a heart.',
      BattleOutcome.rivalHit => 'You lose a heart.',
    };
  }

  /// After the user's miss, what they answered; null after a right one.
  static String? yourAnswerOf(QuizBattleState b) =>
      (b.myRight ?? true) ? null : YourAnswer.lineOf(b.myGiven);

  /// The right answer after the user's miss when the message doesn't
  /// already give it (the friend got it right); null else.
  static String? correctAnswerOf(QuizBattleState b) =>
      (b.myRight ?? true) || b.outcome == BattleOutcome.bothMissed
      ? null
      : 'Correct answer: ${b.round!.correctText}.';

  /// "Points: you +2 · Ara +1".
  static String pointsLineOf(QuizBattleState b) =>
      'Points: you +${b.myGain} · ${b.rivalFirstName} +${b.rivalGain}';

  /// The ice over the screen while a Freeze holds the user's answer.
  static const frostKey = ValueKey('quiz-battle-frost');

  /// "Frozen: your answer unlocks in 3 seconds".
  static String frozenLineOf(QuizBattleState b) =>
      'Frozen: your answer unlocks in ${countNoun(b.lockedSeconds, 'second')}';

  /// What the arena's animated fighters need to know of [hit]: how many
  /// hearts it took, and a Power strike's two blows. The same object for
  /// the same hit, so a clock tick doesn't restart the attack.
  static BossFightOutcome? arenaOutcomeOf(BattleHit? hit) {
    if (hit == null) return null;
    return _outcomes[hit] ??= BossFightOutcome(
      right: !hit.onMe,
      damage: hit.onMe ? 0 : hit.hearts,
      taken: hit.onMe ? hit.hearts : 0,
      powered: !hit.onMe && hit.hearts >= BattleCardRules.powerHits,
      shielded: hit.onMe && hit.blocked,
    );
  }

  static final _outcomes = Expando<BossFightOutcome>();

  /// "You won the battle!", "Ara won the battle", "It's a draw".
  static String resultTitleOf(QuizBattleState b) => switch (b.result) {
    BattleResult.won => 'You won the battle!',
    BattleResult.lost => '${b.rivalFirstName} won the battle',
    BattleResult.draw => "It's a draw",
  };

  /// Why it ended.
  static String resultLineOf(QuizBattleState b) {
    if (b.rivalLeft) return '${b.rivalFirstName} left the battle.';
    if (b.myHearts == 0 || b.rivalHearts == 0) {
      return 'After ${countNoun(b.roundNo, 'round')}.';
    }
    return 'Time ran out after ${countNoun(b.roundNo, 'round')}: '
        'the most hearts left wins.';
  }

  /// "You 5 · Ara 2".
  static String rightLineOf(QuizBattleState b) =>
      'You ${b.myRightAnswers} · ${b.rivalFirstName} ${b.rivalRightAnswers}';

  /// "60 XP converted to 6 study points".
  static String convertedOf(QuizBattleState b) =>
      '${b.xp} XP converted to ${countNoun(b.studyPoints, 'study point')}';

  @override
  ConsumerState<QuizBattleScreen> createState() => _QuizBattleScreenState();
}

class _QuizBattleScreenState extends ConsumerState<QuizBattleScreen>
    with GameSoundHooks {
  Timer? _clock;
  Timer? _advance;

  /// The guide and the power-up cards (D-47).
  late final PlayIntroHost _intro;

  /// The next round is due while a card is up: it waits for "Got it".
  var _advanceWaiting = false;

  QuizBattleController get _controller =>
      ref.read(quizBattleControllerProvider(widget.code).notifier);

  @override
  void initState() {
    super.initState();
    loadSounds(QuizBattleSounds.all);
    final intro = ref.read(playIntroProvider.notifier);
    _intro = PlayIntroHost(
      guide: GameGuide.quizBattle,
      enabled: ref.read(playIntrosProvider),
      sawGuide: ref.read(playIntroProvider).sawGuide(GameGuide.quizBattle),
      isCardSeen: (id) => ref.read(playIntroProvider).sawCard(id),
      onSawGuide: () => unawaited(intro.sawGuide(GameGuide.quizBattle)),
      onSawCard: (id) => unawaited(intro.sawCard(id)),
    )..addListener(_onIntro);
    if (ref.read(streakRunClockProvider)) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_intro.paused) _controller.tick();
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    _intro
      ..removeListener(_onIntro)
      ..dispose();
    super.dispose();
  }

  /// The guide or a card came or went: Back's rule changes, and a round
  /// that waited goes on.
  void _onIntro() {
    hearCard(_intro);
    setState(() {});
    if (!_intro.paused && _advanceWaiting) {
      _advanceWaiting = false;
      unawaited(_controller.next());
    }
  }

  void _goOn() {
    if (_intro.paused) {
      _advanceWaiting = true;
    } else {
      unawaited(_controller.next());
    }
  }

  /// Pops up what the battle brings (D-47): a stop's cards not seen before,
  /// and the friend's card at the reveal.
  void _announce(QuizBattleState? was, QuizBattleState now) {
    final stop = now.stop;
    if (stop == null) return;
    final before = was?.stop;
    if (!stop.revealed && (before == null || before.no != stop.no)) {
      for (var i = 0; i < stop.offers.length; i++) {
        _intro.announce(
          PowerCard.card(
            stop.offers[i],
            kicker: stop.free
                ? QuizBattleScreen.freeKicker
                : QuizBattleScreen.priceKickerOf(stop.priceOf(i)),
          ),
          stripIfSeen: false,
        );
      }
    }
    final played = stop.rivalPlayed;
    if (stop.revealed && !(before?.revealed ?? false) && played != null) {
      _intro.announce(PowerCard.rivalCard(played, now.rivalFirstName));
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  bool _asksToLeave(QuizBattleState? b) =>
      b != null && !b.finished && b.round != null;

  Future<void> _leave() async {
    final b = ref.read(quizBattleControllerProvider(widget.code)).value;
    if (_asksToLeave(b)) {
      final leave = await showLeaveGameSheet(
        context,
        title: QuizBattleScreen.leaveTitle,
        body: QuizBattleScreen.leaveBody,
      );
      if (!leave || !mounted) return;
      await _controller.leave();
      if (!mounted) return;
    }
    _close();
  }

  Future<void> _playAgain() async {
    await _controller.playAgain();
    if (!mounted) return;
    context.pushReplacement(Routes.rushRoom(widget.code));
  }

  @override
  Widget build(BuildContext context) {
    final provider = quizBattleControllerProvider(widget.code);
    keepSounds();
    ref.listen(provider, (before, after) {
      final was = before?.value;
      final now = after.value;
      playCues(QuizBattleSounds.cuesOf(was, now, animate: soundsAnimate));
      if (now == null || now.finished) return;
      _announce(was, now);
      final shown =
          now.showsResult &&
          (was == null ||
              !was.showsResult ||
              was.roundNo != now.roundNo ||
              was.atStop != now.atStop);
      if (shown) {
        _advance?.cancel();
        _advance = Timer(
          now.atStop
              ? QuizBattleScreen.stopRevealDelay
              : QuizBattleScreen.revealDelay,
          _goOn,
        );
      }
    });
    final view = ref.watch(provider);
    final b = view.value;
    final colors = context.colors;

    final Widget body;
    if (b != null && b.round == null) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: StreakRunScreen.noQuestionsTitle,
            message: StreakRunScreen.noQuestionsMessage,
          ),
        ),
      );
    } else if (b != null && b.finished) {
      body = _Results(
        battle: b,
        onMissed: (miss) => showStreakMissedSheet(context, miss),
        onPlayAgain: () => unawaited(_playAgain()),
        onReview: () => context.push(Routes.mistakeBank),
      );
    } else if (b != null) {
      body = _Battle(
        battle: b,
        controller: _controller,
        onInspect: (card) => _intro.show(PowerCard.card(card)),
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
      canPop: !_asksToLeave(b) && !_intro.paused,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _intro.closeTop()) return;
        unawaited(_leave());
      },
      child: PlayIntroLayer(
        host: _intro,
        child: Stack(
          children: [
            Scaffold(
              backgroundColor: colors.surfaceWhite,
              body: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => unawaited(_leave()),
                            tooltip: QuizBattleScreen.closeLabel,
                            icon: Icon(AppIcons.x, color: colors.textSecondary),
                          ),
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                QuizBattleScreen.title,
                                textAlign: TextAlign.center,
                                style: AppTypography.s1.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            key: QuizBattleScreen.guideKey,
                            onPressed: _intro.openGuide,
                            tooltip: QuizBattleScreen.guideLabel,
                            icon: Icon(
                              AppIcons.circleHelp,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: body),
                  ],
                ),
              ),
            ),
            // A Freeze holds the user's answer: ice over the screen.
            Positioned.fill(
              child: FrostOverlay(
                key: QuizBattleScreen.frostKey,
                frozen: b != null && b.stop == null && b.lockedSeconds > 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round: the arena, the clock, the question and the answer.
class _Battle extends StatelessWidget {
  const _Battle({
    required this.battle,
    required this.controller,
    required this.onInspect,
  });

  final QuizBattleState battle;
  final QuizBattleController controller;
  final ValueChanged<BattleCard> onInspect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final round = battle.round!;
    final stop = battle.stop;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        BattlePath(questionNo: battle.roundNo, atStop: stop != null),
        const SizedBox(height: AppSpacing.sm),
        BossFightArena.duel(
          playerHearts: battle.myHearts,
          rivalName: battle.rivalFirstName,
          rivalId: battle.rivalId,
          rivalHearts: battle.rivalHearts,
          maxHearts: QuizBattleRules.hearts,
          strikes: battle.strikes,
          attacker: switch (battle.lastHitByMe) {
            true => BossFightAttacker.player,
            false => BossFightAttacker.enemy,
            null => null,
          },
          shielded: battle.me.shield,
          rivalShielded: battle.rival.shield,
          outcome: QuizBattleScreen.arenaOutcomeOf(battle.lastHit),
          casts: battle.me.played,
        ),
        const SizedBox(height: AppSpacing.sm),
        BattleSides(battle: battle),
        const SizedBox(height: AppSpacing.md),
        if (stop != null)
          BattleStopPanel(
            battle: battle,
            canBuy: controller.canBuy,
            onBuy: controller.buy,
            onChoose: controller.choose,
            onReady: controller.ready,
            onInspect: onInspect,
          )
        else ...[
          StreakClockBar(
            secondsLeft: battle.secondsLeft,
            total: QuizBattleRules.secondsPerRound,
            label: QuizBattleScreen.clockLineOf(battle),
          ),
          const SizedBox(height: AppSpacing.xs),
          ExcludeSemantics(
            child: Text(
              QuizBattleScreen.clockLineOf(battle),
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: QuizPill(label: round.mode.label, icon: AppIcons.shuffle),
          ),
          const SizedBox(height: AppSpacing.sm),
          RoundPrompt(round: round),
          if (battle.lockedSeconds > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            AppAlert(
              title: QuizBattleScreen.frozenLineOf(battle),
              tone: AppAlertTone.info,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (round.isTyped)
            QuestionTypedAnswer(
              // A new box, empty, for each round.
              key: ValueKey(('quiz-battle-typed', battle.roundNo)),
              enabled: battle.canAnswer,
              onChanged: controller.type,
              onSubmitted: controller.submit,
            )
          else
            for (var i = 0; i < round.options.length; i++)
              // A Hint takes this option away: it fades out.
              HintFade(
                gone: round.removed.contains(i),
                child: Padding(
                  padding: EdgeInsets.only(top: i > 0 ? AppSpacing.sm : 0),
                  child: AppAnswerOption(
                    key: QuizBattleScreen.optionKey(i),
                    label: round.options[i],
                    state: _stateOf(i),
                    onTap: battle.canAnswer ? () => controller.answer(i) : null,
                  ),
                ),
              ),
          const SizedBox(height: AppSpacing.md),
          if (battle.revealed)
            _Outcome(battle: battle)
          else if (battle.waiting)
            Text(
              QuizBattleScreen.waitingOf(battle),
              textAlign: TextAlign.center,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
        ],
      ],
    );
  }

  AppAnswerOptionState _stateOf(int i) {
    final round = battle.round!;
    if (battle.myRight == null) return AppAnswerOptionState.idle;
    if (i == round.correctIndex) {
      return i == battle.picked
          ? AppAnswerOptionState.correct
          : battle.revealed
          ? AppAnswerOptionState.revealed
          : AppAnswerOptionState.idle;
    }
    if (i == battle.picked) return AppAnswerOptionState.wrong;
    return AppAnswerOptionState.idle;
  }
}

/// What the round did: green when the user hit, red when hit, grey else.
class _Outcome extends StatelessWidget {
  const _Outcome({required this.battle});

  final QuizBattleState battle;

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = switch (battle.outcome!) {
      BattleOutcome.youHit => (AppColors.sprout50, AppColors.sprout900),
      BattleOutcome.rivalHit => (AppColors.ember50, AppColors.ember700),
      BattleOutcome.tie ||
      BattleOutcome.bothMissed => (AppColors.grey50, AppColors.grey900),
    };
    final given = QuizBattleScreen.yourAnswerOf(battle);
    final correct = QuizBattleScreen.correctAnswerOf(battle);
    return Semantics(
      key: QuizBattleScreen.outcomeKey,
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
              QuizBattleScreen.outcomeTitleOf(battle),
              style: AppTypography.b2.copyWith(color: ink),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              QuizBattleScreen.outcomeMessageOf(battle),
              style: AppTypography.c1.copyWith(color: AppColors.grey900),
            ),
            if (given != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                given,
                key: QuizBattleScreen.yourAnswerKey,
                style: AppTypography.c1.copyWith(color: AppColors.ember700),
              ),
            ],
            if (correct != null)
              Text(
                correct,
                style: AppTypography.c1.copyWith(color: AppColors.grey900),
              ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              QuizBattleScreen.pointsLineOf(battle),
              style: AppTypography.c1Bold.copyWith(color: AppColors.grey900),
            ),
          ],
        ),
      ),
    );
  }
}

/// The results.
class _Results extends StatelessWidget {
  const _Results({
    required this.battle,
    required this.onMissed,
    required this.onPlayAgain,
    required this.onReview,
  });

  final QuizBattleState battle;
  final ValueChanged<MissedQuestion> onMissed;
  final VoidCallback onPlayAgain;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final missed = battle.missed;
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
                  QuizBattleScreen.resultTitleOf(battle),
                  textAlign: TextAlign.center,
                  style: AppTypography.h5.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                QuizBattleScreen.resultLineOf(battle),
                textAlign: TextAlign.center,
                style: AppTypography.b3.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              BossFightArena.duel(
                playerHearts: battle.myHearts,
                rivalName: battle.rivalFirstName,
                rivalId: battle.rivalId,
                rivalHearts: battle.rivalHearts,
                maxHearts: QuizBattleRules.hearts,
                strikes: battle.strikes,
                attacker: null,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: StreakTile(
                      value: QuizBattleScreen.rightLineOf(battle),
                      label: QuizBattleScreen.rightAnswersLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StreakTile(
                      value: '+${battle.xp}',
                      label: StreakRunScreen.xpLabel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (battle.saveFailed)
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
                  child: Text(
                    QuizBattleScreen.convertedOf(battle),
                    style: AppTypography.b4.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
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
                label: QuizBattleScreen.playAgainLabel,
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
