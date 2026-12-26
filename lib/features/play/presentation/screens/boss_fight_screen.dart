import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_sounds.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../application/boss_fight_adventure.dart';
import '../../application/boss_fight_controller.dart';
import '../../application/boss_fight_round.dart';
import '../../application/game_guides.dart';
import '../../application/game_sounds.dart';
import '../../application/missed_answer.dart';
import '../../application/play_intro_controller.dart';
import '../../application/power_cards.dart';
import '../widgets/boss_fight_arena.dart';
import '../widgets/boss_fight_art.dart';
import '../widgets/boss_fight_glyphs.dart';
import '../widgets/boss_fight_map.dart';
import '../widgets/boss_fight_sounds.dart';
import '../widgets/boss_fight_spell_bar.dart';
import '../widgets/hint_fade.dart';
import '../widgets/leave_game_sheet.dart';
import '../widgets/play_intro_layer.dart';
import '../widgets/power_card.dart';
import '../widgets/question_hearts.dart';
import '../widgets/question_typed_answer.dart';
import '../widgets/quiz_pill.dart';
import '../widgets/round_prompt.dart';
import '../widgets/your_answer.dart';

/// Boss Fight (`/play/boss-fight/:quizId`), ClassMeet's own game mode
/// (D-31, D-32; no Figma frame), from the quiz setup in the Boss Fight mode:
/// an adventure through the quiz.
///
/// The map shows the path: an enemy for each question type the quiz allows,
/// easy to hard, then the boss, each with hearts that follow the quiz size;
/// "Start adventure" opens the first fight. In a fight the arena shows the
/// player's fighter and the enemy with their hearts; below it the enemy asks
/// a question in its type (the pill names it): a tap on an option answers a
/// picked round, "Attack" sends a typed one. A right answer hits the enemy,
/// a wrong one lets it hit back and shows the right answer; "Continue"
/// moves on. An enemy down before the boss leads to camp: a heart back,
/// then learn a spell or rest. The results follow the boss's fall or the
/// player's: the tallies and the missed questions, "Fight again" and "Done".
///
/// Once the adventure has started, the close button or Back asks "Leave the
/// fight?" first (the Hourglass waits meanwhile): leaving ends it without
/// its XP and study points. The map and the results leave at once.
///
/// D-47: the how-to-play guide opens over the map the first time, and from
/// the ? in the top bar. When a spell becomes affordable, or the enemy
/// shows its next spell, its card pops up in full the first time ("Cast
/// now" or "Got it") and as a strip after that. The Hourglass waits while
/// the guide or a full card is up.
class BossFightScreen extends ConsumerStatefulWidget {
  const BossFightScreen({
    super.key,
    required this.quizId,
    this.level = BossFightLevel.normal,
  });

  final String quizId;

  /// How hard the fight is (D-37), from the setup.
  final BossFightLevel level;

  static const title = 'Boss Fight';
  static const closeLabel = 'Leave fight';
  static const guideLabel = 'How to play';
  static const guideKey = ValueKey('boss-fight-guide');
  static const castNowLabel = 'Cast now';
  static const leaveTitle = 'Leave the fight?';
  static const leaveBody =
      "Your adventure ends here, and you won't get XP or study points for "
      'it.';

  // The map.
  static const mapTitle = 'Your adventure';
  static const kitTitle = 'You start with';
  static const startLabel = 'Start adventure';

  // Camp.
  static const rewardHeading = 'Choose a power-up';
  static const chooseLabel = 'Choose';
  static const restKicker = '+1 heart';
  static const restFullKicker = 'Hearts full';
  static const pathHeading = 'The path';
  static const restLabel = 'Rest';
  static const restDetail = 'Get 1 more heart back instead of a spell.';
  static const restFullDetail = 'Your hearts are full: go on without a spell.';

  // A fight.
  static const attackLabel = 'Attack';
  static const continueLabel = 'Continue';
  static const campLabel = 'Go to camp';
  static const resultsLabel = 'See results';
  static const pickHint = 'Pick the right answer to attack.';
  static const claimHeading = RoundPrompt.claimHeading;
  static const effectKey = ValueKey('boss-fight-effect');
  static const armorKey = ValueKey('boss-fight-armor');
  static const intentLineKey = ValueKey('boss-fight-intent-line');
  static const yourAnswerKey = ValueKey('boss-fight-your-answer');

  // The results.
  static const wonTitle = 'Adventure complete!';
  static const wonMessage = 'You beat every enemy on the path and the boss.';
  static const lostMessage = 'Review the answers below and try again.';
  static const rightsLabel = 'Right answers';
  static const mistakesLabel = 'Mistakes';
  static const enemiesLabel = 'Enemies defeated';
  static const missedHeading = 'Review your mistakes';
  static const noAnswer = YourAnswer.none;
  static const rewardFailed =
      "Couldn't save this adventure. Your XP and study points weren't added.";
  static const rewardKey = ValueKey('boss-fight-reward');
  static const againLabel = 'Fight again';
  static const doneLabel = 'Done';
  static const noQuestionsTitle = 'No questions to fight with';
  static const noQuestionsMessage =
      'This quiz has no questions yet. Pick another quiz.';

  static const startKey = ValueKey('boss-fight-start');
  static const restKey = ValueKey('boss-fight-rest');
  static const attackKey = ValueKey('boss-fight-attack');
  static const continueKey = ValueKey('boss-fight-continue');
  static const modeKey = ValueKey('boss-fight-mode');

  /// The key of option [i] of the round on screen.
  static Key optionKey(int i) => ValueKey('boss-fight-option-$i');

  /// The key of the camp reward that teaches [spell].
  static Key learnKey(PlayerSpell spell) =>
      ValueKey('boss-fight-learn-${spell.name}');

  /// The map's line: how many enemies stand before the boss, and why their
  /// hearts are what they are.
  static String mapMessageOf(BossFightState fight) {
    final enemies = fight.stages.length - 1;
    final questions = fight.questions.length;
    final path = switch (enemies) {
      0 => 'Beat the boss.',
      1 => 'Beat 1 enemy, then the boss.',
      _ => 'Beat $enemies enemies, then the boss.',
    };
    final count = questions == 1 ? '1 question' : '$questions questions';
    return '$path Their hearts follow this quiz’s $count.';
  }

  /// The player's kit on the map: "5 hearts · Shield, Hint".
  static String kitOf(BossFightState fight) =>
      '${BossFightRules.playerHearts} hearts · spells: '
      '${fight.known.map((s) => s.label).join(', ')}';

  /// Camp's title: "Fib Sprite defeated!".
  static String campTitleOf(BossFightState fight) =>
      '${fight.enemy.label} defeated!';

  /// Camp's line: the heart back on arrival.
  static String campMessageOf(BossFightState fight) => fight.healed > 0
      ? 'You rest at camp and get ${fight.healed} heart back.'
      : 'You rest at camp. Your hearts are full.';

  /// A spell offered at camp, as a card: "Costs 3 charge".
  static PowerCard campCardOf(PlayerSpell spell) => PowerCard(
    id: 'camp.${spell.name}',
    title: spell.label,
    line: spell.description,
    art: PlayArt.ofSpell(spell),
    kicker: 'Costs ${spell.cost} charge',
  );

  /// Rest at camp, as a card.
  static PowerCard restCardOf(BossFightState fight) {
    final full = fight.playerHearts >= BossFightRules.playerHearts;
    return PowerCard(
      id: 'camp.rest',
      title: restLabel,
      line: full ? restFullDetail : restDetail,
      art: PlayArt.camp,
      kicker: full ? restFullKicker : restKicker,
    );
  }

  /// The outcome card's title after a right answer.
  static String hitTitleOf(BossFightOutcome outcome) {
    if (outcome.damage == 0) return 'Armor broken!';
    if (outcome.damage > 1) return 'Power strike!';
    return 'Direct hit!';
  }

  /// What a right answer did: the enemy down, its armor, the boss's next
  /// type, the charge it gave.
  static String hitMessageOf(BossFightState fight) {
    final outcome = fight.outcome!;
    final parts = <String>[];
    if (fight.enemyHearts <= 0) {
      parts.add(
        fight.current.isBoss
            ? 'That was the final blow.'
            : '${fight.enemy.label} is down.',
      );
    } else {
      if (outcome.armorBroken) {
        parts.add(
          outcome.damage == 0
              ? 'Your answer broke its armor. The next one hits.'
              : 'One hit broke its armor, the other landed.',
        );
      }
      final to = outcome.switchedTo;
      if (to != null) {
        parts.add('The boss switched the next questions to ${to.label}.');
      } else if (outcome.anchored) {
        parts.add('Your anchor held: the boss keeps ${fight.mode.label}.');
      }
    }
    if (outcome.charged > 0) parts.add('+${outcome.charged} charge.');
    return parts.join(' ');
  }

  /// The outcome card's title after a wrong answer.
  static String missTitleOf(BossFightState fight) {
    final outcome = fight.outcome!;
    if (outcome.timedOut) return "Time's up!";
    if (outcome.shielded) return 'Your shield held!';
    return '${fight.enemy.label} hits back!';
  }

  /// What a wrong answer did: the right answer, a Regenerate, and the
  /// boss's type that stays.
  static String missMessageOf(BossFightState fight) {
    final outcome = fight.outcome!;
    final parts = ['Correct answer: ${fight.round!.correctText}.'];
    if (outcome.regenerated) parts.add('${fight.enemy.label} healed 1 heart.');
    if (fight.current.isBoss && !fight.isFinalBlow) {
      parts.add('The type stays ${fight.mode.label}.');
    }
    return parts.join(' ');
  }

  /// The miss card's line with what the player answered; null when the
  /// Hourglass ran out before an answer.
  static String? missedAnswerOf(BossFightState fight) {
    if (fight.outcome!.timedOut || fight.missed.isEmpty) return null;
    final given = fight.missed.last.given;
    return given == null ? null : YourAnswer.of(given);
  }

  /// The line under the arena for the spell the enemy casts next.
  static String intentOf(BossFightState fight, EnemySpell spell) =>
      'Next, ${fight.enemy.label} casts ${spell.label}. ${spell.warning}';

  /// The Hourglass's seconds left: "14 s".
  static String secondsOf(int seconds) => '$seconds s';

  /// How a spell's chip looks now.
  static BossFightSpellState spellStateOf(
    BossFightState fight,
    PlayerSpell spell,
  ) {
    final on = switch (spell) {
      PlayerSpell.shield => fight.shield,
      PlayerSpell.powerStrike => fight.powerStrike,
      PlayerSpell.anchor => fight.anchor,
      PlayerSpell.hint || PlayerSpell.heal => false,
    };
    if (on) return BossFightSpellState.on;
    return fight.canCast(spell)
        ? BossFightSpellState.ready
        : BossFightSpellState.off;
  }

  /// The results' title when the player falls: who stopped them.
  /// "110 XP converted to 11 study points".
  static String rewardOf(BossFightState fight) =>
      '${fight.xp} XP converted to '
      '${countNoun(fight.studyPoints, 'study point')}';

  /// How the XP adds up (D-32).
  static String get rewardDetail =>
      '${BossFightRules.xpPerRight} XP per right answer, '
      '${BossFightRules.xpPerEnemy} per enemy before the boss, '
      '${BossFightRules.xpForBoss} for the boss.';

  static String lostTitleOf(BossFightState fight) =>
      '${fight.enemy.label} stopped you';

  @override
  ConsumerState<BossFightScreen> createState() => _BossFightScreenState();
}

class _BossFightScreenState extends ConsumerState<BossFightScreen> {
  BossFightArgs get _args => (quizId: widget.quizId, level: widget.level);

  /// Ticks the Hourglass; the controller ignores it on other rounds.
  Timer? _clock;

  /// "Leave the fight?" is open: the Hourglass waits.
  bool _asking = false;

  /// The guide and the power-up cards (D-47).
  late final PlayIntroHost _intro;

  /// The card in full on screen, to hear each new one.
  PowerCard? _heardCard;

  /// The spells the charge paid for when the last round began, and the
  /// round whose enemy spell was shown: what pops up is what is new.
  var _affordable = <PlayerSpell>{};
  (int, int)? _intentAt;

  BossFightController get _controller =>
      ref.read(bossFightControllerProvider(_args).notifier);

  @override
  void initState() {
    super.initState();
    ref.read(gameSoundsProvider).load(BossFightSounds.all);
    final intro = ref.read(playIntroProvider.notifier);
    _intro = PlayIntroHost(
      guide: GameGuide.bossFight,
      enabled: ref.read(playIntrosProvider),
      sawGuide: ref.read(playIntroProvider).sawGuide(GameGuide.bossFight),
      isCardSeen: (id) => ref.read(playIntroProvider).sawCard(id),
      onSawGuide: () => unawaited(intro.sawGuide(GameGuide.bossFight)),
      onSawCard: (id) => unawaited(intro.sawCard(id)),
      cardTime: ref.read(bossFightCardTimeProvider),
      tapToClose: true,
    )..addListener(_onIntro);
    if (ref.read(bossFightClockProvider)) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_asking && !_intro.paused) _controller.tick();
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _intro
      ..removeListener(_onIntro)
      ..dispose();
    super.dispose();
  }

  /// The guide or a card came or went: Back's rule changes with it.
  void _onIntro() {
    final card = _intro.popup;
    if (card != null && !identical(card, _heardCard)) {
      ref.read(gameSoundsProvider).play(AppSound.cardPop);
    }
    _heardCard = card;
    setState(() {});
  }

  void _sound(BossFightState? before, BossFightState? after) {
    ref
        .read(gameSoundsProvider)
        .playAll(
          BossFightSounds.cuesOf(
            before,
            after,
            animate: AppMotion.of(context, AppMotion.standard) > Duration.zero,
          ),
        );
  }

  /// Pops up what a new round brings (D-47): the enemy's next spell (in
  /// full every time), and each spell the charge now pays for.
  void _announce(BossFightState? fight) {
    if (fight == null || fight.isEmpty) return;
    if (fight.phase == BossFightPhase.ready) {
      _affordable = {};
      _intentAt = null;
      _intro.clear();
      return;
    }
    if (!fight.canAnswer) return;
    final intent = fight.intent;
    final at = (fight.stage, fight.turn);
    if (intent != null && at != _intentAt) {
      _intentAt = at;
      // The enemy's spell pops up every time: the fight comes alive.
      _intro.announce(PowerCard.enemy(intent, fight.enemy), always: true);
    }
    final affordable = {
      for (final spell in fight.known)
        if (fight.charge >= spell.cost) spell,
    };
    for (final spell in affordable.difference(_affordable)) {
      _intro.announce(
        PowerCard.spell(spell),
        actionLabel: fight.canCast(spell) ? BossFightScreen.castNowLabel : null,
        onAction: () => _controller.cast(spell),
      );
    }
    _affordable = affordable;
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  /// An adventure under way (in a fight or at camp) asks before it is left.
  bool _asksToLeave(BossFightState? fight) =>
      fight != null &&
      !fight.isEmpty &&
      switch (fight.phase) {
        BossFightPhase.ready ||
        BossFightPhase.won ||
        BossFightPhase.lost => false,
        BossFightPhase.camp ||
        BossFightPhase.answering ||
        BossFightPhase.playerHit ||
        BossFightPhase.enemyHit => true,
      };

  Future<void> _leave() async {
    if (_asking) return;
    if (_asksToLeave(ref.read(bossFightControllerProvider(_args)).value)) {
      _asking = true;
      final leave = await showLeaveGameSheet(
        context,
        title: BossFightScreen.leaveTitle,
        body: BossFightScreen.leaveBody,
      );
      _asking = false;
      if (!leave || !mounted) return;
    }
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final provider = bossFightControllerProvider(_args);
    final view = ref.watch(provider);
    final fight = view.value;
    final controller = _controller;
    final colors = context.colors;
    // Loads the fighters while the map is on screen.
    ref.watch(bossFightArtProvider);
    // Keeps the sounds loaded while the game is open.
    ref.watch(gameSoundsProvider);
    ref.listen(provider, (before, next) {
      _sound(before?.value, next.value);
      _announce(next.value);
    });

    final Widget body;
    if (fight != null && fight.isEmpty) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: BossFightScreen.noQuestionsTitle,
            message: BossFightScreen.noQuestionsMessage,
          ),
        ),
      );
    } else if (fight != null) {
      body = switch (fight.phase) {
        BossFightPhase.ready => _Start(fight: fight, onStart: controller.start),
        BossFightPhase.camp => _Camp(
          fight: fight,
          onLearn: controller.learn,
          onRest: controller.rest,
          onInspect: _intro.show,
        ),
        BossFightPhase.won || BossFightPhase.lost => _Results(
          fight: fight,
          onAgain: controller.restart,
          onDone: _close,
        ),
        BossFightPhase.answering ||
        BossFightPhase.playerHit ||
        BossFightPhase.enemyHit => _Fight(
          fight: fight,
          controller: controller,
          // The spell from camp pops on the first question, once a
          // power-up card or the guide is out of the way.
          popFresh: fight.turn == 0 && !_intro.paused,
        ),
      };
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
      canPop: !_asksToLeave(fight) && !_intro.paused,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _intro.closeTop()) return;
        unawaited(_leave());
      },
      child: PlayIntroLayer(
        host: _intro,
        child: Scaffold(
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
                        tooltip: BossFightScreen.closeLabel,
                        icon: Icon(AppIcons.x, color: colors.textSecondary),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            BossFightScreen.title,
                            textAlign: TextAlign.center,
                            style: AppTypography.s1.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        key: BossFightScreen.guideKey,
                        onPressed: _intro.openGuide,
                        tooltip: BossFightScreen.guideLabel,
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
      ),
    );
  }
}

/// A scrolling page with a pinned bottom part (a button, a hint).
class _Page extends StatelessWidget {
  const _Page({required this.children, this.bottom});

  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final bottom = this.bottom;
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
              children: children,
            ),
          ),
        ),
        if (bottom != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: bottom,
          ),
      ],
    );
  }
}

/// A page's title and line under it.
class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.h3.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// A section's heading.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.s2.copyWith(color: context.colors.textPrimary),
      ),
    );
  }
}

/// The map before the first fight: the path, the player's kit, "Start".
class _Start extends StatelessWidget {
  const _Start({required this.fight, required this.onStart});

  final BossFightState fight;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _Page(
      bottom: AppButton(
        key: BossFightScreen.startKey,
        label: BossFightScreen.startLabel,
        leadingIcon: AppIcons.swords,
        expand: true,
        onPressed: onStart,
      ),
      children: [
        const SizedBox(height: AppSpacing.xs),
        _Heading(
          title: BossFightScreen.mapTitle,
          message: BossFightScreen.mapMessageOf(fight),
        ),
        const SizedBox(height: AppSpacing.lg),
        BossFightMap(stages: fight.stages, defeated: 0),
        const SizedBox(height: AppSpacing.md),
        MergeSemantics(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.sage50,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  BossFightScreen.kitTitle,
                  style: AppTypography.c1Bold.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  BossFightScreen.kitOf(fight),
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Camp after an enemy: the heart back, the power-up to pick (a row of
/// cards: each spell on offer, and Rest), the path. A tap on a card shows
/// it in full; its Choose button picks it.
class _Camp extends StatelessWidget {
  const _Camp({
    required this.fight,
    required this.onLearn,
    required this.onRest,
    required this.onInspect,
  });

  final BossFightState fight;
  final ValueChanged<PlayerSpell> onLearn;
  final VoidCallback onRest;
  final ValueChanged<PowerCard> onInspect;

  @override
  Widget build(BuildContext context) {
    final choices = [
      for (final spell in fight.offers)
        (
          BossFightScreen.campCardOf(spell),
          BossFightScreen.learnKey(spell),
          () => onLearn(spell),
        ),
      (BossFightScreen.restCardOf(fight), BossFightScreen.restKey, onRest),
    ];
    return _Page(
      children: [
        const SizedBox(height: AppSpacing.xs),
        _Heading(
          title: BossFightScreen.campTitleOf(fight),
          message: BossFightScreen.campMessageOf(fight),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: QuestionHearts(
            left: fight.playerHearts,
            max: BossFightRules.playerHearts,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _SectionTitle(BossFightScreen.rewardHeading),
        const SizedBox(height: AppSpacing.sm),
        // The cards share one height, so the buttons line up.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (card, key, onChoose)) in choices.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PowerCardView(
                          card: card,
                          size: PowerCardSize.medium,
                          onTap: () => onInspect(card),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AppButton(
                        key: key,
                        label: BossFightScreen.chooseLabel,
                        size: AppButtonSize.small,
                        expand: true,
                        onPressed: onChoose,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _SectionTitle(BossFightScreen.pathHeading),
        const SizedBox(height: AppSpacing.sm),
        BossFightMap(stages: fight.stages, defeated: fight.defeated),
      ],
    );
  }
}

/// The attacker of the arena's last strike.
BossFightAttacker? _attackerOf(BossFightState fight) => switch (fight.phase) {
  BossFightPhase.playerHit => BossFightAttacker.player,
  BossFightPhase.enemyHit => BossFightAttacker.enemy,
  _ => null,
};

/// The arena for the fight in progress.
class _Arena extends StatelessWidget {
  const _Arena({required this.fight});

  final BossFightState fight;

  @override
  Widget build(BuildContext context) {
    return BossFightArena(
      playerHearts: fight.playerHearts,
      enemy: fight.enemy,
      enemyHearts: fight.enemyHearts,
      enemyMax: fight.current.hearts,
      strikes: fight.strikes,
      attacker: _attackerOf(fight),
      intent: fight.intent?.glyph,
      armored: fight.armor,
      shielded: fight.shield,
      outcome: fight.outcome,
      casts: fight.casts,
      spell: fight.effect,
    );
  }
}

/// A fight in progress: the arena, the round and what happened.
class _Fight extends StatelessWidget {
  const _Fight({
    required this.fight,
    required this.controller,
    required this.popFresh,
  });

  final BossFightState fight;
  final BossFightController controller;

  /// The spell learned at camp pops in the bar ([BossFightSpellBar]).
  final bool popFresh;

  @override
  Widget build(BuildContext context) {
    final round = fight.round!;
    final effect = fight.effect;
    final intent = fight.intent;
    final seconds = fight.secondsLeft;
    return _Page(
      bottom: fight.answered
          ? _Outcome(fight: fight, onContinue: controller.next)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BossFightSpellBar(
                  charge: fight.charge,
                  maxCharge: BossFightRules.maxCharge,
                  spells: fight.known,
                  silenced: fight.silenced,
                  fresh: fight.fresh,
                  popFresh: popFresh,
                  stateOf: (spell) =>
                      BossFightScreen.spellStateOf(fight, spell),
                  onCast: controller.cast,
                ),
                if (round.isTyped) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    key: BossFightScreen.attackKey,
                    label: BossFightScreen.attackLabel,
                    leadingIcon: AppIcons.swords,
                    expand: true,
                    onPressed: fight.canSubmit ? controller.submit : null,
                  ),
                ],
              ],
            ),
      children: [
        _Arena(fight: fight),
        if (fight.armor) ...[
          const SizedBox(height: AppSpacing.xs),
          _SpellLine(
            key: BossFightScreen.armorKey,
            glyph: EnemySpell.armor.glyph,
            text: EnemySpell.armor.active,
          ),
        ],
        if (effect != null && effect != EnemySpell.armor) ...[
          const SizedBox(height: AppSpacing.xs),
          _SpellLine(
            key: BossFightScreen.effectKey,
            glyph: effect.glyph,
            text: effect.active,
            trailing: seconds == null
                ? null
                : BossFightScreen.secondsOf(seconds),
          ),
        ],
        if (intent != null) ...[
          const SizedBox(height: AppSpacing.xs),
          _SpellLine(
            key: BossFightScreen.intentLineKey,
            glyph: intent.glyph,
            text: BossFightScreen.intentOf(fight, intent),
            upcoming: true,
          ),
        ],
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
        RoundPrompt(round: round),
        const SizedBox(height: AppSpacing.md),
        if (round.isTyped)
          QuestionTypedAnswer(
            // A new box, empty, for each round; a Hint keeps it.
            key: ValueKey(('boss-fight-typed', fight.stage, fight.turn)),
            enabled: fight.canAnswer,
            onChanged: controller.type,
            onSubmitted: controller.submit,
          )
        else ...[
          _Options(fight: fight, onAnswer: controller.answer),
          if (fight.canAnswer) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              BossFightScreen.pickHint,
              textAlign: TextAlign.center,
              style: AppTypography.c1.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// An enemy spell under the arena: one on the round on screen (Plume-50),
/// or the one it casts next (white with a Plume line).
class _SpellLine extends StatelessWidget {
  const _SpellLine({
    super.key,
    required this.glyph,
    required this.text,
    this.trailing,
    this.upcoming = false,
  });

  final IconData glyph;
  final String text;

  /// The Hourglass's seconds, at the end of the line.
  final String? trailing;
  final bool upcoming;

  static const glyphSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: upcoming ? AppColors.white : AppColors.plume50,
          border: Border.all(
            color: upcoming ? AppColors.plume100 : AppColors.plume50,
          ),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Row(
          children: [
            Icon(glyph, size: glyphSize, color: AppColors.plume500),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                text,
                style: AppTypography.c1.copyWith(color: AppColors.grey900),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Text(
                trailing,
                style: AppTypography.c1Bold.copyWith(color: AppColors.plume500),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The options of a picked round (those a Hint takes away fade out); after
/// the answer the right one is green and a wrong pick is marked.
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
    final round = fight.round!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < round.options.length; i++)
          HintFade(
            gone: round.removed.contains(i),
            child: Padding(
              padding: EdgeInsets.only(top: i > 0 ? AppSpacing.sm : 0),
              child: AppAnswerOption(
                key: BossFightScreen.optionKey(i),
                label: round.options[i],
                state: _stateOf(i),
                onTap: fight.canAnswer ? () => onAnswer(i) : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// What the last answer did, and "Continue" (or "Go to camp", "See
/// results").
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
    final toCamp =
        fight.isFinalBlow && fight.enemyHearts <= 0 && !fight.current.isBoss;
    final given = hit ? null : BossFightScreen.missedAnswerOf(fight);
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
                  hit
                      ? BossFightScreen.hitTitleOf(fight.outcome!)
                      : BossFightScreen.missTitleOf(fight),
                  style: AppTypography.b2.copyWith(color: ink),
                ),
                if (given != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    given,
                    key: BossFightScreen.yourAnswerKey,
                    style: AppTypography.c1.copyWith(color: ink),
                  ),
                ],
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
          label: toCamp
              ? BossFightScreen.campLabel
              : fight.isFinalBlow
              ? BossFightScreen.resultsLabel
              : BossFightScreen.continueLabel,
          expand: true,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

/// The end of the adventure: who won, the tallies, the missed questions.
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
    return _Page(
      bottom: Row(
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
      children: [
        _Arena(fight: fight),
        const SizedBox(height: AppSpacing.lg),
        _Heading(
          title: won
              ? BossFightScreen.wonTitle
              : BossFightScreen.lostTitleOf(fight),
          message: won
              ? BossFightScreen.wonMessage
              : BossFightScreen.lostMessage,
        ),
        const SizedBox(height: AppSpacing.lg),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Tally(
                  label: BossFightScreen.rightsLabel,
                  value: '${fight.rights}',
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _Tally(
                  label: BossFightScreen.mistakesLabel,
                  value: '${fight.missed.length}',
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _Tally(
                  label: BossFightScreen.enemiesLabel,
                  value: '${fight.defeated}/${fight.stages.length}',
                ),
              ),
            ],
          ),
        ),
        if (fight.rewardFailed) ...[
          const SizedBox(height: AppSpacing.md),
          const AppAlert(
            title: BossFightScreen.rewardFailed,
            tone: AppAlertTone.error,
          ),
        ] else if (fight.xp > 0) ...[
          const SizedBox(height: AppSpacing.md),
          _Reward(fight: fight),
        ],
        if (fight.missed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              BossFightScreen.missedHeading,
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
          ),
          for (final miss in fight.missed) ...[
            const SizedBox(height: AppSpacing.sm),
            _Missed(miss: miss),
          ],
        ],
      ],
    );
  }
}

/// The XP the adventure earned and the study points it became.
class _Reward extends StatelessWidget {
  const _Reward({required this.fight});

  final BossFightState fight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Container(
        key: BossFightScreen.rewardKey,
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
              BossFightScreen.rewardOf(fight),
              style: AppTypography.b4.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              BossFightScreen.rewardDetail,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number and its label on Sage-50.
class _Tally extends StatelessWidget {
  const _Tally({required this.label, required this.value});

  final String label;
  final String value;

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
              value,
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

/// A missed question: its prompt, the type it came in, and the answer.
class _Missed extends StatelessWidget {
  const _Missed({required this.miss});

  final MissedRound miss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final round = miss.round;
    final given = miss.given;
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
            const SizedBox(height: AppSpacing.xxs),
            Text(
              YourAnswer.lineOf(given),
              style: AppTypography.c1.copyWith(color: AppColors.ember700),
            ),
          ],
        ),
      ),
    );
  }
}
