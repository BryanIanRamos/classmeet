import 'dart:math';

import 'package:flutter/material.dart';
import 'package:rive/rive.dart' show File;

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/mascot.dart';
import '../../application/boss_fight_adventure.dart';
import '../../application/boss_fight_controller.dart';
import 'boss_fight_arena.dart';
import 'boss_fight_art.dart';
import 'boss_fight_backdrop.dart';
import 'boss_fight_marks.dart';

/// How one attack is timed, from its start: when the attacker crosses the
/// arena, when its blows land, and when it is home again. The times follow
/// the attack's animation in the Rive file.
enum BossFightStrike {
  /// The owl's punch, the rival's too.
  hero(
    out: (120, 260),
    back: (450, 680),
    blows: [280],
    overlap: 0.65,
    total: Duration(milliseconds: 700),
  ),

  /// The hero's Power strike: two blows, the second the big one.
  heroPower(
    out: (300, 450),
    back: (950, 1180),
    blows: [480, 800],
    overlap: 0.65,
    total: Duration(milliseconds: 1200),
  ),
  enemy(
    out: (180, 380),
    back: (500, 700),
    blows: [420],
    overlap: 0.55,
    total: Duration(milliseconds: 700),
  );

  const BossFightStrike({
    required this.out,
    required this.back,
    required this.blows,
    required this.overlap,
    required this.total,
  });

  /// From when to when, in milliseconds, it runs out and back.
  final (int, int) out;
  final (int, int) back;

  /// When each blow lands, in milliseconds.
  final List<int> blows;

  /// How far the attacker's square ends up over the target's, as a share
  /// of its side, so that the blow touches.
  final double overlap;
  final Duration total;

  /// How far across the attacker is [ms] into the strike: 0 at home, 1 at
  /// its target.
  double reachAt(double ms) {
    if (ms <= out.$1 || ms >= back.$2) return 0;
    if (ms < out.$2) {
      return Curves.easeIn.transform((ms - out.$1) / (out.$2 - out.$1));
    }
    if (ms <= back.$1) return 1;
    return 1 - Curves.easeInOut.transform((ms - back.$1) / (back.$2 - back.$1));
  }
}

/// The animated fighters of a [BossFightArena] (D-38): the Hero Owl on the
/// left in [heroLook], the enemy on the right. In a duel ([enemy] null) the
/// rival is an owl too, in [rivalLook], facing the user (D-44).
///
/// Each new [strikes] plays one attack: the attacker crosses over, the other
/// side is hurt when the blow lands, and only then falls or loses its guard.
/// What the blow led to follows it: the boss switches the type, an enemy
/// heals, the hero cheers. A spell of either side plays when it is cast,
/// and an enemy's warning when its [intent] comes up. With reduced motion
/// both stand still and only their poses change.
class BossFightActors extends StatefulWidget {
  const BossFightActors({
    super.key,
    required this.file,
    required this.enemy,
    required this.playerHearts,
    required this.enemyHearts,
    required this.strikes,
    required this.attacker,
    required this.outcome,
    required this.casts,
    required this.spell,
    required this.intent,
    required this.armored,
    required this.shielded,
    this.heroLook = OwlLook.starter,
    this.rivalLook = OwlLook.starter,
    this.light = BossFightLight.daylight,
  });

  final File file;

  /// The scene's light on both fighters, and their shadows' darkness.
  final BossFightLight light;

  /// How the user's owl is dressed (D-44).
  final OwlLook heroLook;

  /// How the rival's owl is dressed in a duel.
  final OwlLook rivalLook;
  final BossFightEnemy? enemy;
  final int playerHearts;
  final int enemyHearts;
  final int strikes;
  final BossFightAttacker? attacker;

  /// What the last strike did; null in a duel, where every strike costs one
  /// heart.
  final BossFightOutcome? outcome;
  final int casts;
  final EnemySpell? spell;
  final IconData? intent;
  final bool armored;
  final bool shielded;

  /// The side of a character's square. The character itself fills about
  /// four fifths of it.
  static const size = 160.0;

  /// Where the "−1" starts, from the square's top.
  static const damageTop = 24.0;
  static const damageTime = Duration(milliseconds: 450);

  /// How long a blow's hurt plays before what follows it.
  static const hurtTime = Duration(milliseconds: 600);

  @override
  State<BossFightActors> createState() => _BossFightActorsState();
}

/// Something that happens partway through a strike.
typedef _Cue = ({int ms, VoidCallback run});

class _BossFightActorsState extends State<BossFightActors>
    with SingleTickerProviderStateMixin {
  final _hero = GlobalKey<BossFightActorState>();
  final _foe = GlobalKey<BossFightActorState>();

  late final AnimationController _clock = AnimationController(vsync: this)
    ..addListener(_runCues)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(_sync);
    });

  BossFightStrike _strike = BossFightStrike.hero;
  var _cues = <_Cue>[];

  /// The blows that cost a heart, in milliseconds into the strike.
  var _damage = const <int>[];

  // The poses on screen: they follow the widget, but wait for the blow.
  late bool _heroDown;
  late bool _foeDown;
  late bool _heroGuard;
  late bool _foeGuard;
  late bool _cheer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  bool get _playing => _clock.isAnimating;
  double get _ms =>
      _clock.value * (_clock.duration ?? Duration.zero).inMilliseconds;

  void _syncPoses() {
    _heroDown = widget.playerHearts <= 0;
    _foeDown = widget.enemyHearts <= 0;
    _heroGuard = widget.shielded;
    _foeGuard = widget.armored;
  }

  void _sync() {
    _syncPoses();
    _cheer = _foeDown && !_heroDown;
  }

  @override
  void didUpdateWidget(BossFightActors old) {
    super.didUpdateWidget(old);
    final animate = AppMotion.of(context, _strike.total) > Duration.zero;
    // A restart counts from zero again: no attack to play.
    if (widget.strikes > old.strikes && widget.attacker != null && animate) {
      _startStrike(widget.attacker!);
      return;
    }
    // A clock ticking in a duel must not cut the attack short; a new round
    // does.
    final changed =
        widget.strikes != old.strikes ||
        widget.enemy != old.enemy ||
        widget.outcome != old.outcome ||
        widget.spell != old.spell ||
        widget.intent != old.intent ||
        widget.armored != old.armored ||
        widget.shielded != old.shielded ||
        widget.playerHearts != old.playerHearts ||
        widget.enemyHearts != old.enemyHearts;
    if (changed) {
      _clock.stop();
      _cues = [];
      _sync();
    }
    if (widget.casts > old.casts) _hero.currentState?.play(BossFightMove.cast);
    if (widget.enemy != old.enemy) return;
    if (widget.spell != old.spell) {
      final move = switch (widget.spell) {
        EnemySpell.silence => BossFightMove.silence,
        EnemySpell.blind => BossFightMove.blind,
        EnemySpell.hourglass => BossFightMove.hourglass,
        // Armor is a pose, and Regenerate plays when it heals.
        EnemySpell.armor || EnemySpell.regenerate || null => null,
      };
      if (move != null) _foe.currentState?.play(move);
    }
    if (widget.intent != null && widget.intent != old.intent) {
      _foe.currentState?.play(BossFightMove.warn);
    }
  }

  void _startStrike(BossFightAttacker attacker) {
    final outcome = widget.outcome;
    final byHero = attacker == BossFightAttacker.player;
    final power = outcome?.powered ?? false;
    _strike = switch (attacker) {
      BossFightAttacker.player when power => BossFightStrike.heroPower,
      BossFightAttacker.enemy when widget.enemy != null =>
        BossFightStrike.enemy,
      _ => BossFightStrike.hero,
    };
    final (from, target) = byHero ? (_hero, _foe) : (_foe, _hero);
    final hearts = byHero ? outcome?.damage ?? 1 : outcome?.taken ?? 1;
    final blows = _strike.blows;
    // Armor takes the first blow, so the hearts go with the last ones.
    _damage = blows.sublist(max(0, blows.length - hearts));
    final total = _strike.total.inMilliseconds;
    final after = blows.last + BossFightActors.hurtTime.inMilliseconds;
    _cues = [
      for (final ms in blows)
        (
          ms: ms,
          run: () {
            target.currentState?.play(BossFightMove.hurt);
            // The first blow breaks the guard; a fall waits for the last.
            setState(() {
              _heroGuard = widget.shielded;
              _foeGuard = widget.armored;
              if (ms == blows.last) _syncPoses();
            });
          },
        ),
      if (outcome?.switchedTo != null)
        (
          ms: after,
          run: () => _foe.currentState?.play(BossFightMove.switchType),
        ),
      if (outcome?.regenerated ?? false)
        (
          ms: max(after, total),
          run: () => _foe.currentState?.play(BossFightMove.regenerate),
        ),
    ];
    final end = [
      total,
      blows.last + BossFightActors.damageTime.inMilliseconds,
      _cues.last.ms,
    ].reduce(max);
    from.currentState?.play(
      power && byHero ? BossFightMove.powerStrike : BossFightMove.attack,
    );
    _clock
      ..duration = Duration(milliseconds: end)
      ..forward(from: 0);
  }

  void _runCues() {
    final now = _ms;
    while (_cues.isNotEmpty && _cues.first.ms <= now) {
      _cues.removeAt(0).run();
    }
  }

  @override
  Widget build(BuildContext context) {
    final animate = AppMotion.of(context, _strike.total) > Duration.zero;
    final hero = BossFightActor(
      key: _hero,
      file: widget.file,
      character: BossFightCharacter.hero,
      guarded: _heroGuard,
      defeated: _heroDown,
      victory: _cheer,
      animate: animate,
      look: widget.heroLook,
    );
    final enemy = widget.enemy;
    final rival = enemy == null
        ? BossFightCharacter.hero
        : BossFightCharacter.of(enemy);
    final foe = BossFightActor(
      key: _foe,
      file: widget.file,
      character: rival,
      guarded: _foeGuard,
      defeated: _foeDown,
      animate: animate,
      look: widget.rivalLook,
    );
    final intent = widget.intent;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const size = BossFightActors.size;
        double shadowWidth(BossFightCharacter character) =>
            size * BossFightFootShadow.widthShare * character.scale;
        final byHero = widget.attacker != BossFightAttacker.enemy;
        // A smaller foe stands further in, so a blow has further to go.
        final reach = max(
          0.0,
          width - (1 + _strike.overlap) * size + rival.insetIn(size),
        );
        Widget side({
          required Key key,
          required bool isHero,
          required BossFightCharacter character,
          required Widget child,
        }) => Positioned(
          key: key,
          left: isHero ? 0 : null,
          right: isHero ? null : 0,
          // The feet stand on the arena's footing.
          bottom: BossFightArena.footing - size * (1 - character.feet),
          width: size,
          height: size,
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, child) {
              final attacks = _playing && byHero == isHero;
              final dx = attacks ? _strike.reachAt(_ms) * reach : 0.0;
              return Transform.translate(
                offset: Offset(isHero ? dx : -dx, 0),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    Positioned(
                      left: (size - shadowWidth(character)) / 2,
                      top:
                          size * character.feet -
                          shadowWidth(character) *
                              BossFightFootShadow.heightShare /
                              2,
                      width: shadowWidth(character),
                      height:
                          shadowWidth(character) *
                          BossFightFootShadow.heightShare,
                      child: BossFightFootShadow(alpha: widget.light.shadow),
                    ),
                    Positioned.fill(
                      child: Transform.scale(
                        scale: character.scale,
                        alignment: Alignment(0, 2 * character.feet - 1),
                        child: child,
                      ),
                    ),
                    if (_playing && byHero != isHero)
                      for (final blow in _damage)
                        if ((_ms - blow) /
                                BossFightActors.damageTime.inMilliseconds
                            case final t when t > 0 && t < 1)
                          Positioned(
                            top:
                                BossFightActors.damageTop +
                                character.dropIn(size),
                            child: BossFightDamage(progress: t),
                          ),
                  ],
                ),
              );
            },
            child: BossFightLit(
              light: widget.light,
              onLeft: isHero,
              child: child,
            ),
          ),
        );
        final heroSide = side(
          key: BossFightArena.playerKey,
          isHero: true,
          character: BossFightCharacter.hero,
          child: hero,
        );
        final foeSide = side(
          key: BossFightArena.enemyKey,
          isHero: false,
          character: rival,
          child: enemy != null
              ? foe
              // The rival faces the user.
              : Transform.flip(flipX: true, child: foe),
        );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // The attacker passes in front.
            if (byHero) ...[foeSide, heroSide] else ...[heroSide, foeSide],
            if (intent != null)
              Positioned(
                key: BossFightArena.intentKey,
                right: size - BossFightIntentBubble.size - rival.insetIn(size),
                bottom: size - AppSpacing.sm - rival.dropIn(size),
                child: BossFightIntentBubble(glyph: intent),
              ),
          ],
        );
      },
    );
  }
}
