import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../application/boss_fight_adventure.dart';
import 'boss_fight_glyphs.dart';

/// How a spell's chip looks: ready to cast, on (cast and waiting for its
/// moment), or not now.
enum BossFightSpellState { ready, on, off }

/// The player's spells in a Boss Fight (D-32): the charge, as pips that
/// fill with right answers, and a chip per spell with its glyph, name and
/// cost. A ready chip is Sage-50 and casts on tap; a spell that is on
/// (Shield, Power strike, Anchor waiting for their moment) is filled Sage;
/// the rest are grey. A long press shows what the spell does.
///
/// The spell learned at the last camp ([fresh]) wears a New tag; with
/// [popFresh] its chip also pops in and glows a few times, so the player
/// sees it while answering (reduced motion: the tag only).
class BossFightSpellBar extends StatelessWidget {
  const BossFightSpellBar({
    super.key,
    required this.charge,
    required this.maxCharge,
    required this.spells,
    required this.stateOf,
    required this.onCast,
    this.silenced = false,
    this.fresh,
    this.popFresh = false,
  });

  final int charge;
  final int maxCharge;

  /// The spells the player knows, in the order learned.
  final List<PlayerSpell> spells;
  final BossFightSpellState Function(PlayerSpell spell) stateOf;
  final ValueChanged<PlayerSpell> onCast;

  /// The enemy's Silence is on: a note replaces the charge's label.
  final bool silenced;

  /// The spell learned at the last camp: its chip wears the New tag.
  final PlayerSpell? fresh;

  /// [fresh]'s chip pops in and glows (once, when this turns true).
  final bool popFresh;

  static const chargeLabel = 'Charge';
  static const silencedLabel = 'Silenced: no spells this question';
  static const onLabel = 'on';
  static const newLabel = 'New';

  static const pipSize = 10.0;
  static const chipHeight = 40.0;
  static const glyphSize = 18.0;
  static const costSize = 20.0;
  static const checkSize = 12.0;

  /// The key of [spell]'s chip.
  static Key spellKey(PlayerSpell spell) =>
      ValueKey('boss-fight-spell-${spell.name}');

  /// The key of [spell]'s New tag.
  static Key newKey(PlayerSpell spell) =>
      ValueKey('boss-fight-spell-new-${spell.name}');

  /// How long the fresh chip's pop and glow last.
  static const popDuration = Duration(milliseconds: 2400);

  /// What a screen reader hears for the charge: "Charge 4 of 6".
  static String chargeOf(int charge, int max) => 'Charge $charge of $max';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: silenced ? silencedLabel : chargeOf(charge, maxCharge),
          excludeSemantics: true,
          child: Row(
            children: [
              Flexible(
                child: Text(
                  silenced ? silencedLabel : chargeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.c1Bold.copyWith(
                    color: silenced ? AppColors.plume500 : AppColors.grey900,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              for (var i = 0; i < maxCharge; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xxs),
                Container(
                  width: pipSize,
                  height: pipSize,
                  decoration: BoxDecoration(
                    color: i < charge ? AppColors.sage500 : AppColors.grey200,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final spell in spells)
              if (spell == fresh)
                _FreshPop(
                  spell: spell,
                  play: popFresh,
                  child: _SpellChip(
                    key: spellKey(spell),
                    spell: spell,
                    state: stateOf(spell),
                    fresh: true,
                    onCast: () => onCast(spell),
                  ),
                )
              else
                _SpellChip(
                  key: spellKey(spell),
                  spell: spell,
                  state: stateOf(spell),
                  onCast: () => onCast(spell),
                ),
          ],
        ),
      ],
    );
  }
}

class _SpellChip extends StatelessWidget {
  const _SpellChip({
    super.key,
    required this.spell,
    required this.state,
    required this.onCast,
    this.fresh = false,
  });

  final PlayerSpell spell;
  final BossFightSpellState state;
  final VoidCallback onCast;

  /// Learned at the last camp: a screen reader hears "new spell".
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final (fill, border, ink, badge) = switch (state) {
      BossFightSpellState.ready => (
        AppColors.sage50,
        AppColors.sage300,
        AppColors.sage700,
        AppColors.sage100,
      ),
      BossFightSpellState.on => (
        AppColors.sage500,
        AppColors.sage500,
        AppColors.onFill,
        AppColors.sage700,
      ),
      BossFightSpellState.off => (
        AppColors.grey50,
        AppColors.grey200,
        AppColors.grey400,
        AppColors.grey100,
      ),
    };
    final ready = state == BossFightSpellState.ready;
    final on = state == BossFightSpellState.on;
    final status = on ? BossFightSpellBar.onLabel : '${spell.cost} charge';
    return Tooltip(
      message: spell.description,
      excludeFromSemantics: true,
      child: AppTapTarget(
        child: Semantics(
          button: true,
          enabled: ready,
          label: fresh
              ? '${spell.label}, new spell, $status. ${spell.description}'
              : '${spell.label}, $status. ${spell.description}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: ready ? onCast : null,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: BossFightSpellBar.chipHeight,
              padding: const EdgeInsets.only(
                left: AppSpacing.sm,
                right: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: fill,
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    spell.glyph,
                    size: BossFightSpellBar.glyphSize,
                    color: ink,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    spell.label,
                    style: AppTypography.c1Bold.copyWith(color: ink),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: BossFightSpellBar.costSize,
                      minHeight: BossFightSpellBar.costSize,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badge,
                      shape: BoxShape.circle,
                    ),
                    child: on
                        ? const Icon(
                            AppIcons.check,
                            size: BossFightSpellBar.checkSize,
                            color: AppColors.onFill,
                          )
                        : Text(
                            '${spell.cost}',
                            style: AppTypography.c3Bold.copyWith(color: ink),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The fresh chip: a New tag on its top right corner and, when [play]
/// turns true, a pop (it springs up from smaller) and three glows. Once
/// played it stays still; reduced motion shows the tag without moving.
class _FreshPop extends StatefulWidget {
  const _FreshPop({
    required this.spell,
    required this.play,
    required this.child,
  });

  final PlayerSpell spell;
  final bool play;
  final Widget child;

  static const startScale = 0.6;
  static const glows = 3;
  static const glowBlur = 14.0;
  static const glowSpread = 3.0;
  static const glowAlpha = 0.5;

  /// Below this the glow is off (the last pulse ends near 0).
  static const glowFloor = 0.01;
  static const tagHeight = 16.0;

  /// How far the tag sits above and right of the chip's corner.
  static const tagOffset = -8.0;

  /// Parts of the animation: the pop, the tag, the glows.
  static const popPart = Interval(0, 0.3, curve: Curves.elasticOut);
  static const tagPart = Interval(0.1, 0.35, curve: Curves.easeOutBack);
  static const glowStart = 0.25;

  @override
  State<_FreshPop> createState() => _FreshPopState();
}

class _FreshPopState extends State<_FreshPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: BossFightSpellBar.popDuration,
    value: 1,
  );
  var _played = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybePlay();
  }

  @override
  void didUpdateWidget(_FreshPop old) {
    super.didUpdateWidget(old);
    _maybePlay();
  }

  void _maybePlay() {
    if (_played || !widget.play) return;
    _played = true;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _motion.forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  /// The glow's strength at [t]: [_FreshPop.glows] pulses, none at the end.
  static double _glowAt(double t) {
    if (t <= _FreshPop.glowStart) return 0;
    final u = (t - _FreshPop.glowStart) / (1 - _FreshPop.glowStart);
    return math.sin(u * _FreshPop.glows * math.pi).abs();
  }

  @override
  Widget build(BuildContext context) {
    final tag = ExcludeSemantics(
      child: Container(
        key: BossFightSpellBar.newKey(widget.spell),
        height: _FreshPop.tagHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.sage700,
          border: Border.all(color: AppColors.onFill),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Text(
          BossFightSpellBar.newLabel,
          style: AppTypography.c3Bold.copyWith(color: AppColors.onFill),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _motion,
      child: widget.child,
      builder: (context, chip) {
        final t = _motion.value;
        final pop = _FreshPop.popPart.transform(t);
        final glow = _glowAt(t);
        final shown = _FreshPop.tagPart.transform(t);
        return Transform.scale(
          scale: _FreshPop.startScale + (1 - _FreshPop.startScale) * pop,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  boxShadow: [
                    if (glow > _FreshPop.glowFloor)
                      BoxShadow(
                        color: AppColors.sage500.withValues(
                          alpha: _FreshPop.glowAlpha * glow,
                        ),
                        blurRadius: _FreshPop.glowBlur * glow,
                        spreadRadius: _FreshPop.glowSpread * glow,
                      ),
                  ],
                ),
                child: chip,
              ),
              Positioned(
                top: _FreshPop.tagOffset,
                right: _FreshPop.tagOffset,
                child: Transform.scale(scale: shown, child: tag),
              ),
            ],
          ),
        );
      },
    );
  }
}
