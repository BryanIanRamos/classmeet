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
class BossFightSpellBar extends StatelessWidget {
  const BossFightSpellBar({
    super.key,
    required this.charge,
    required this.maxCharge,
    required this.spells,
    required this.stateOf,
    required this.onCast,
    this.silenced = false,
  });

  final int charge;
  final int maxCharge;

  /// The spells the player knows, in the order learned.
  final List<PlayerSpell> spells;
  final BossFightSpellState Function(PlayerSpell spell) stateOf;
  final ValueChanged<PlayerSpell> onCast;

  /// The enemy's Silence is on: a note replaces the charge's label.
  final bool silenced;

  static const chargeLabel = 'Charge';
  static const silencedLabel = 'Silenced: no spells this question';
  static const onLabel = 'on';

  static const pipSize = 10.0;
  static const chipHeight = 40.0;
  static const glyphSize = 18.0;
  static const costSize = 20.0;
  static const checkSize = 12.0;

  /// The key of [spell]'s chip.
  static Key spellKey(PlayerSpell spell) =>
      ValueKey('boss-fight-spell-${spell.name}');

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
  });

  final PlayerSpell spell;
  final BossFightSpellState state;
  final VoidCallback onCast;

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
        AppColors.white,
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
          label: '${spell.label}, $status. ${spell.description}',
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
                            color: AppColors.white,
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
