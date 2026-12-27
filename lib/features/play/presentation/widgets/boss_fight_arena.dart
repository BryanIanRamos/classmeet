import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/mascot.dart';
import '../../../profile/application/mascot_providers.dart';
import '../../application/boss_fight_adventure.dart';
import '../../application/boss_fight_controller.dart';
import '../../application/boss_fight_round.dart';
import 'boss_fight_actors.dart';
import 'boss_fight_art.dart';
import 'boss_fight_backdrop.dart';
import 'boss_fight_fighters.dart';
import 'boss_fight_marks.dart';
import 'question_hearts.dart';

/// Who struck last in a Boss Fight.
enum BossFightAttacker { player, enemy }

/// The stage of a Boss Fight (D-31, D-32): a sky with a sun and clouds, a
/// row of triangle trees, the ground, the player's fighter on the left and
/// the enemy on the right, and both sides' hearts at the top: the player's
/// as hearts, the enemy's (as many as the quiz size gives) as "♥ 3/4".
///
/// The fighters are the animated characters of [bossFightArtProvider]
/// ([BossFightActors], D-38); without that file they are plain shapes
/// ([BossFightHero], [BossFightFoe]), which the next lines describe.
///
/// Each new [strikes] plays one attack by [attacker]: the attacker lunges
/// and swings its front arm, the other one shakes, flashes and shows "−1".
/// A side out of hearts is squashed flat. With reduced motion the attack is
/// skipped and only the hearts change.
///
/// [BossFightArena.duel] is a Quiz Battle's stage (D-37): the user against
/// a friend, each side the owl its player dressed (D-44), both with
/// hearts.
class BossFightArena extends ConsumerStatefulWidget {
  const BossFightArena({
    super.key,
    required this.playerHearts,
    required BossFightEnemy this.enemy,
    required this.enemyHearts,
    required this.enemyMax,
    required this.strikes,
    required this.attacker,
    this.intent,
    this.armored = false,
    this.shielded = false,
    this.outcome,
    this.casts = 0,
    this.spell,
  }) : rivalName = null,
       rivalId = null,
       playerMax = BossFightRules.playerHearts;

  /// The user against [rivalName], both with [maxHearts] at most (D-40: a
  /// Quiz Battle has its own number). [shielded] and [rivalShielded] ring
  /// a side whose Shield is up; [outcome] tells the animated fighters how
  /// many hearts a strike took (none when blocked); [casts] counts the
  /// user's cards played.
  const BossFightArena.duel({
    super.key,
    required this.playerHearts,
    required String this.rivalName,
    this.rivalId,
    required int rivalHearts,
    required this.strikes,
    required this.attacker,
    int maxHearts = BossFightRules.playerHearts,
    this.shielded = false,
    bool rivalShielded = false,
    this.outcome,
    this.casts = 0,
  }) : enemy = null,
       enemyHearts = rivalHearts,
       enemyMax = maxHearts,
       playerMax = maxHearts,
       intent = null,
       armored = rivalShielded,
       spell = null;

  final int playerHearts;

  /// The player's hearts at the start.
  final int playerMax;

  /// The enemy; null in a duel.
  final BossFightEnemy? enemy;

  /// The friend a duel is against; null in a Boss Fight.
  final String? rivalName;

  /// Their person id, whose owl the rival wears (D-44); the starter owl
  /// when null.
  final String? rivalId;
  final int enemyHearts;

  /// The enemy's hearts at the start of its fight.
  final int enemyMax;
  final int strikes;
  final BossFightAttacker? attacker;

  /// The glyph of the spell the enemy casts next, in a bubble over it.
  final IconData? intent;

  /// The enemy's Armor is up: a Sky ring around it.
  final bool armored;

  /// The player's Shield is on: a Sage ring around the fighter.
  final bool shielded;

  /// What the last strike did, for the animated fighters: a Power strike,
  /// the hearts it cost, a switched type, a heal.
  final BossFightOutcome? outcome;

  /// The player's spells so far: the animated hero casts each one.
  final int casts;

  /// The enemy's spell on the round on screen, which the animated enemy
  /// casts.
  final EnemySpell? spell;

  static const height = 220.0;

  /// How long one attack takes.
  static const strikeDuration = Duration(milliseconds: 700);

  /// How far the attacker travels, as a share of the space between them.
  static const lungeShare = 0.7;

  /// How far the one hit shakes, and how many times.
  static const shake = 6.0;
  static const shakes = 5;

  /// The ground's share of the height, and where the fighters stand on it.
  static const groundShare = 0.28;
  static const footing = AppSpacing.md;

  static const playerLabel = 'You';
  static const damageText = BossFightDamage.text;

  static const playerKey = ValueKey('boss-fight-player');
  static const enemyKey = ValueKey('boss-fight-enemy');
  static const intentKey = ValueKey('boss-fight-intent');

  /// A guard ring: how far it stands out from the fighter, and its width.
  static const guardOutset = 4.0;
  static const guardWidth = 2.0;

  @override
  ConsumerState<BossFightArena> createState() => _BossFightArenaState();
}

class _BossFightArenaState extends ConsumerState<BossFightArena>
    with SingleTickerProviderStateMixin {
  late final AnimationController _strike = AnimationController(
    vsync: this,
    duration: BossFightArena.strikeDuration,
  );

  /// Out to the target, a beat there, and back.
  static final _lunge = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 35,
    ),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 15),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 50,
    ),
  ]);

  /// The part of the attack in which the target is hit.
  static const _hit = Interval(0.3, 0.8);

  @override
  void didUpdateWidget(BossFightArena old) {
    super.didUpdateWidget(old);
    // A restart counts from zero again: no attack to play.
    if (widget.strikes > old.strikes && widget.attacker != null) {
      if (AppMotion.of(context, BossFightArena.strikeDuration) ==
          Duration.zero) {
        _strike.value = 0;
      } else {
        _strike.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _strike.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fallDuration = AppMotion.of(context, AppMotion.standard);
    final art = ref.watch(bossFightArtProvider);
    final file = art.value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: SizedBox(
        height: BossFightArena.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final gap =
                width -
                2 * AppSpacing.lg -
                BossFightHero.size.width -
                (widget.enemy == null
                    ? BossFightHero.size.width
                    : BossFightFoe.sizeOf(widget.enemy!).width);
            final reach = max(0.0, gap) * BossFightArena.lungeShare;
            return Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: file == null
                        ? const CustomPaint(painter: _BackdropPainter())
                        : BossFightBackdropArt(
                            file: file,
                            backdrop: BossFightBackdrop.of(widget.enemy),
                            animate: fallDuration > Duration.zero,
                            fallback: const CustomPaint(
                              painter: _BackdropPainter(),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Row(
                    children: [
                      Expanded(
                        child: _Side(
                          label: BossFightArena.playerLabel,
                          hearts: QuestionHearts(
                            left: widget.playerHearts,
                            max: widget.playerMax,
                          ),
                          alignment: Alignment.centerLeft,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _Side(
                          label: widget.rivalName ?? widget.enemy!.label,
                          hearts: widget.enemy == null
                              ? QuestionHearts(
                                  left: widget.enemyHearts,
                                  max: widget.enemyMax,
                                )
                              : _HeartCount(
                                  left: widget.enemyHearts,
                                  max: widget.enemyMax,
                                ),
                          alignment: Alignment.centerRight,
                        ),
                      ),
                    ],
                  ),
                ),
                if (file != null)
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: BossFightActors(
                        file: file,
                        enemy: widget.enemy,
                        playerHearts: widget.playerHearts,
                        enemyHearts: widget.enemyHearts,
                        strikes: widget.strikes,
                        attacker: widget.attacker,
                        outcome: widget.outcome,
                        casts: widget.casts,
                        spell: widget.spell,
                        intent: widget.intent,
                        armored: widget.armored,
                        shielded: widget.shielded,
                        light: BossFightBackdrop.of(widget.enemy).light,
                        heroLook: ref.watch(myOwlLookProvider),
                        rivalLook: switch (widget.rivalId) {
                          final id? => ref.watch(owlLookOfProvider(id)),
                          null => OwlLook.starter,
                        },
                      ),
                    ),
                  )
                // While the characters load the stage waits for them.
                else if (!art.isLoading)
                  Positioned(
                    left: AppSpacing.lg,
                    right: AppSpacing.lg,
                    bottom: BossFightArena.footing,
                    child: ExcludeSemantics(
                      child: AnimatedBuilder(
                        animation: _strike,
                        builder: (context, _) {
                          final t = _strike.value;
                          final lunge = _strike.isAnimating
                              ? _lunge.transform(t)
                              : 0.0;
                          final hitT = _hit.transform(t);
                          final hit =
                              _strike.isAnimating && hitT > 0 && hitT < 1;
                          final byPlayer =
                              widget.attacker == BossFightAttacker.player;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _Fighter(
                                key: BossFightArena.playerKey,
                                dx: byPlayer
                                    ? lunge * reach
                                    : _shakeOf(hit, hitT),
                                flash: !byPlayer && hit,
                                damage: !byPlayer && _strike.isAnimating
                                    ? hitT
                                    : null,
                                fallen: widget.playerHearts <= 0,
                                fallDuration: fallDuration,
                                guard: widget.shielded
                                    ? AppColors.sage300
                                    : null,
                                child: BossFightHero(
                                  punch: byPlayer ? lunge : 0,
                                ),
                              ),
                              const Spacer(),
                              _Fighter(
                                key: BossFightArena.enemyKey,
                                dx: byPlayer
                                    ? _shakeOf(hit, hitT)
                                    : -lunge * reach,
                                flash: byPlayer && hit,
                                damage: byPlayer && _strike.isAnimating
                                    ? hitT
                                    : null,
                                fallen: widget.enemyHearts <= 0,
                                fallDuration: fallDuration,
                                guard: widget.armored
                                    ? (widget.enemy == null
                                          ? AppColors.sage300
                                          : AppColors.sky500)
                                    : null,
                                intent: widget.intent,
                                child: switch (widget.enemy) {
                                  final enemy? => BossFightFoe(
                                    enemy: enemy,
                                    punch: byPlayer ? 0 : lunge,
                                  ),
                                  // The rival faces the user.
                                  null => Transform.flip(
                                    flipX: true,
                                    child: BossFightHero(
                                      punch: byPlayer ? 0 : lunge,
                                      body: BossFightHero.rivalBody,
                                      limb: BossFightHero.rivalLimb,
                                    ),
                                  ),
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static double _shakeOf(bool hit, double t) =>
      hit ? sin(t * pi * 2 * BossFightArena.shakes) * BossFightArena.shake : 0;
}

/// A side's name and hearts, on a white tag: "You, 2 of 5 hearts left".
/// The tag keeps to its half of the arena: on a narrow screen or with large
/// text it shrinks to fit instead of overflowing.
class _Side extends StatelessWidget {
  const _Side({
    required this.label,
    required this.hearts,
    required this.alignment,
  });

  final String label;
  final Widget hearts;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: MergeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadii.xs),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTypography.c1Bold.copyWith(
                    color: AppColors.grey900,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                hearts,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An enemy's hearts as one heart and "3/4": its count follows the quiz
/// size, too many to draw one by one.
class _HeartCount extends StatelessWidget {
  const _HeartCount({required this.left, required this.max});

  final int left;
  final int max;

  @override
  Widget build(BuildContext context) {
    final shown = left.clamp(0, max);
    return Semantics(
      label: '$shown of $max hearts left',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppIcons.heart,
            size: QuestionHearts.iconSize,
            color: shown > 0
                ? QuestionHearts.fullColor
                : QuestionHearts.lostColor,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            '$shown/$max',
            style: AppTypography.c1Bold.copyWith(color: AppColors.grey900),
          ),
        ],
      ),
    );
  }
}

/// A fighter moved by [dx], faded while [flash], with a rising "−1" while
/// [damage] (0 to 1) runs, and squashed flat when [fallen].
class _Fighter extends StatelessWidget {
  const _Fighter({
    super.key,
    required this.dx,
    required this.flash,
    required this.damage,
    required this.fallen,
    required this.fallDuration,
    required this.child,
    this.guard,
    this.intent,
  });

  final double dx;
  final bool flash;
  final double? damage;
  final bool fallen;
  final Duration fallDuration;
  final Widget child;

  /// The colour of a guard ring around the fighter; null for none.
  final Color? guard;

  /// A spell glyph in a bubble over the fighter; null for none.
  final IconData? intent;

  /// The fighter's opacity while it flashes, and once it has fallen.
  static const _flashOpacity = 0.4;
  static const _fallenOpacity = 0.6;

  /// How much a knocked-out fighter widens and flattens.
  static const _squashWiden = 0.2;
  static const _squashFlatten = 0.55;

  @override
  Widget build(BuildContext context) {
    final damage = this.damage;
    return Transform.translate(
      offset: Offset(dx, 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Knocked out: squashed flat where it stood, and faded.
          TweenAnimationBuilder<double>(
            tween: Tween(end: fallen ? 1 : 0),
            duration: fallDuration,
            builder: (context, t, child) => Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(
                1 + _squashWiden * t,
                1 - _squashFlatten * t,
                1,
              ),
              child: Opacity(
                opacity: 1 - (1 - _fallenOpacity) * t,
                child: child,
              ),
            ),
            child: Opacity(opacity: flash ? _flashOpacity : 1, child: child),
          ),
          if (guard case final guard?)
            Positioned(
              left: -BossFightArena.guardOutset,
              right: -BossFightArena.guardOutset,
              top: -BossFightArena.guardOutset,
              bottom: -BossFightArena.guardOutset,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: guard,
                      width: BossFightArena.guardWidth,
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                ),
              ),
            ),
          if (intent case final intent?)
            Positioned(
              top: -BossFightIntentBubble.size - AppSpacing.xs,
              child: BossFightIntentBubble(
                key: BossFightArena.intentKey,
                glyph: intent,
              ),
            ),
          if (damage != null && damage > 0 && damage < 1)
            Positioned(top: 0, child: BossFightDamage(progress: damage)),
        ],
      ),
    );
  }
}

/// The backdrop: Sky-100 sky with a Talon-300 sun and white clouds, Sprout-100
/// hills, a row of two-tier triangle trees (Sprout-500 and Sprout-700 on
/// Talon-900 trunks) and Sprout-300 ground.
class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  /// Trees as (x, height) shares of the stage: x of the trunk, height of
  /// the tree. Kept clear of the middle, where the fighters meet.
  static const _trees = [
    (0.04, 0.30),
    (0.12, 0.42),
    (0.21, 0.34),
    (0.30, 0.24),
    (0.68, 0.26),
    (0.77, 0.38),
    (0.86, 0.30),
    (0.95, 0.44),
  ];

  /// Clouds as (x, y, scale) shares.
  static const _clouds = [(0.36, 0.34, 1.0), (0.66, 0.44, 0.8)];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizon = h * (1 - BossFightArena.groundShare);

    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.sky100);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.36),
      h * 0.1,
      Paint()..color = AppColors.talon300,
    );
    final cloud = Paint()..color = AppColors.onFill;
    for (final (x, y, scale) in _clouds) {
      final r = h * 0.06 * scale;
      final c = Offset(w * x, h * y);
      canvas
        ..drawCircle(c, r, cloud)
        ..drawCircle(c + Offset(r * 1.1, r * 0.3), r * 0.8, cloud)
        ..drawCircle(c - Offset(r * 1.1, -r * 0.3), r * 0.75, cloud);
    }

    // Hills behind the trees.
    final hills = Paint()..color = AppColors.sprout100;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.2, horizon),
          width: w * 0.7,
          height: h * 0.3,
        ),
        hills,
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.8, horizon),
          width: w * 0.8,
          height: h * 0.36,
        ),
        hills,
      );

    for (var i = 0; i < _trees.length; i++) {
      final (x, share) = _trees[i];
      _tree(
        canvas,
        Offset(w * x, horizon + h * 0.04),
        h * share,
        i.isEven ? AppColors.sprout500 : AppColors.sprout700,
      );
    }

    canvas.drawRect(
      Rect.fromLTRB(0, horizon, w, h),
      Paint()..color = AppColors.sprout300,
    );
  }

  /// A tree standing on [base]: a trunk under two stacked triangles.
  static void _tree(Canvas canvas, Offset base, double height, Color color) {
    final trunkHeight = height * 0.22;
    final trunkWidth = height * 0.12;
    canvas.drawRect(
      Rect.fromLTWH(
        base.dx - trunkWidth / 2,
        base.dy - trunkHeight,
        trunkWidth,
        trunkHeight,
      ),
      Paint()..color = AppColors.talon900,
    );
    final crown = height - trunkHeight;
    final leaves = Paint()..color = color;
    for (final (from, to, width) in [(0.0, 0.62, 0.62), (0.38, 1.0, 0.44)]) {
      final bottom = base.dy - trunkHeight - crown * from;
      final top = base.dy - trunkHeight - crown * to;
      final half = height * width / 2;
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, top)
          ..lineTo(base.dx + half, bottom)
          ..lineTo(base.dx - half, bottom)
          ..close(),
        leaves,
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => false;
}
