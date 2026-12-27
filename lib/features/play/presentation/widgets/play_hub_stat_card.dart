import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/illustrated_card.dart';

/// The two stat cards of the Play hub (frame 122): their colour, icon and
/// copy.
enum PlayHubStatTone {
  /// "Study points": Sky-300 fill and border, the trophy.
  points(
    AppColors.sky300,
    AppIcons.trophy,
    'Study points',
    'Keep practicing!',
    AppImages.playCardPoints,
  ),

  /// "Talon credits": Talon-300 fill and border, the coins. The design's
  /// "Earn more by studying" became "For AI features": Talons are paid only
  /// (D-33).
  talons(
    AppColors.talon300,
    AppIcons.coins,
    'Talon credits',
    'For AI features',
    AppImages.playCardTalons,
  );

  const PlayHubStatTone(
    this.fill,
    this.icon,
    this.label,
    this.caption,
    this.art,
  );

  final Color fill;
  final IconData icon;

  /// Text-free card art (1.8): the trophy or the coins on their clouds.
  final AppImage art;

  /// The name next to the icon.
  final String label;

  /// The line under the number.
  final String caption;
}

/// A stat card of the Play hub (frame 122, "Frame 1193" and "Frame 1194"): a
/// 16 icon beside the name (C2), the balance in H2 and a caption (C3).
///
/// 193×106 on the 428 frame, radius 16, the fill doubling as the border. The
/// 159×78 content block sits 17 from the sides and 14 from the top and bottom
/// (the card's 106 less the block, halved): the icon row is 16 tall, the
/// number 48 and the caption 14, nothing between them. The icon is Talon-500
/// on both cards and the text Grey-900. The art (the trophy and the coins on
/// their clouds) comes with the tone; [art] replaces it.
///
/// The card is static (the design has no link on it). A long number shrinks
/// to fit the width instead of wrapping; the name and the caption wrap to a
/// second line at large text sizes and the card grows.
class PlayHubStatCard extends StatelessWidget {
  const PlayHubStatCard({
    super.key,
    required this.tone,
    required this.value,
    this.art,
  });

  final PlayHubStatTone tone;

  /// The balance shown in H2.
  final int value;

  /// Text-free card art in place of the tone's own.
  final AppImage? art;

  /// Card height in the design.
  static const height = 106.0;

  /// Space above and below the content block: (106 − 78) ÷ 2.
  static const _verticalPadding = 14.0;

  /// The content starts 16 in from the card's edge, plus the 1 the border
  /// covers ([IllustratedCard] draws it over the padding).
  static const _horizontalPadding = AppSpacing.md + IllustratedCard.borderWidth;

  static const iconSize = 16.0;

  /// Space between the icon and the name (spec "Frame 1159": gap 10).
  static const _iconGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppSemanticColors.fixedLight;
    final ink = colors.textPrimary;
    return MergeSemantics(
      child: IllustratedCard(
        art: art ?? tone.art,
        color: tone.fill.fixedLight,
        minHeight: height,
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: _verticalPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(tone.icon, size: iconSize, color: colors.iconWarning),
                const SizedBox(width: _iconGap),
                Flexible(
                  child: Text(
                    tone.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c2.copyWith(color: ink),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '$value',
                maxLines: 1,
                softWrap: false,
                style: AppTypography.h2.copyWith(color: ink),
              ),
            ),
            Text(
              tone.caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c3.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
