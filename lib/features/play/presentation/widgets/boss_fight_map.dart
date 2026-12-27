import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/boss_fight_adventure.dart';
import 'boss_fight_glyphs.dart';
import 'question_hearts.dart';

/// The path of a Boss Fight adventure (D-32), top to bottom: one stop per
/// enemy, the boss last. Each stop shows the enemy's glyph, name, question
/// type, spells and hearts (which follow the quiz size). The enemies down
/// are ticked in Sprout, the next one is filled in Sage, the rest are grey,
/// with a line between the stops.
class BossFightMap extends StatelessWidget {
  const BossFightMap({super.key, required this.stages, required this.defeated});

  final List<BossFightStage> stages;

  /// Enemies down so far: the stop after them is the next fight.
  final int defeated;

  static const stopSize = 40.0;
  static const glyphSize = 20.0;
  static const lineWidth = 2.0;

  static const bossTag = 'Boss';
  static const defeatedLabel = 'defeated';
  static const nextLabel = 'next';
  static const aheadLabel = 'ahead';

  /// The key of stop [i].
  static Key stopKey(int i) => ValueKey('boss-fight-stop-$i');

  /// A stop's line under its name: the type it asks in and what it casts.
  static String detailOf(BossFightStage stage) {
    final spells = stage.enemy.spells.map((s) => s.label).join(', ');
    final type = stage.isBoss
        ? 'Starts in ${stage.mode.label}, then switches'
        : stage.mode.label;
    return '$type · casts $spells';
  }

  /// "3 hearts", "1 heart".
  static String heartsOf(int hearts) =>
      hearts == 1 ? '1 heart' : '$hearts hearts';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < stages.length; i++)
          _Stop(
            key: stopKey(i),
            stage: stages[i],
            status: i < defeated
                ? _Status.defeated
                : i == defeated
                ? _Status.next
                : _Status.ahead,
            // The line below the stop: Sprout once the way past it is clear.
            line: i == stages.length - 1
                ? null
                : i < defeated
                ? AppColors.sprout300
                : AppColors.grey200,
          ),
      ],
    );
  }
}

enum _Status { defeated, next, ahead }

class _Stop extends StatelessWidget {
  const _Stop({
    super.key,
    required this.stage,
    required this.status,
    required this.line,
  });

  final BossFightStage stage;
  final _Status status;

  /// The line to the next stop; null on the last.
  final Color? line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enemy = stage.enemy;
    final (fill, ink, glyph) = switch (status) {
      _Status.defeated => (
        AppColors.sprout500,
        AppColors.onFill,
        AppIcons.check,
      ),
      _Status.next => (AppColors.sage500, AppColors.onFill, enemy.glyph),
      _Status.ahead => (AppColors.grey100, AppColors.grey500, enemy.glyph),
    };
    final statusLabel = switch (status) {
      _Status.defeated => BossFightMap.defeatedLabel,
      _Status.next => BossFightMap.nextLabel,
      _Status.ahead => BossFightMap.aheadLabel,
    };
    final detail = BossFightMap.detailOf(stage);
    final hearts = BossFightMap.heartsOf(stage.hearts);
    final line = this.line;
    return Semantics(
      label: '${enemy.label}, $detail, $hearts, $statusLabel',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: BossFightMap.stopSize,
              child: Column(
                children: [
                  Container(
                    width: BossFightMap.stopSize,
                    height: BossFightMap.stopSize,
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      glyph,
                      size: BossFightMap.glyphSize,
                      color: ink,
                    ),
                  ),
                  if (line != null)
                    Expanded(
                      child: Container(
                        width: BossFightMap.lineWidth,
                        color: line,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: line == null ? 0 : AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          enemy.label,
                          style: AppTypography.s2.copyWith(
                            color: status == _Status.ahead
                                ? colors.textSecondary
                                : colors.textPrimary,
                          ),
                        ),
                        if (stage.isBoss) const _BossTag(),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      detail,
                      style: AppTypography.c1.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    AppIcons.heart,
                    size: QuestionHearts.iconSize,
                    color: QuestionHearts.fullColor,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    '${stage.hearts}',
                    style: AppTypography.c1Bold.copyWith(
                      color: AppColors.grey900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Boss" on Plume-50.
class _BossTag extends StatelessWidget {
  const _BossTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.plume50,
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
      child: Text(
        BossFightMap.bossTag,
        style: AppTypography.c3Bold.copyWith(color: AppColors.plume500),
      ),
    );
  }
}
