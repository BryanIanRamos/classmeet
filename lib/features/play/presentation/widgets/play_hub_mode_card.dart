import 'package:flutter/material.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/illustrated_card.dart';

/// A quiz type on the Play hub (frame 122's mode card, "Frame 1150" and
/// "Frame 1152"; D-37 puts Standard, Solo Quiz Game and With Friends Quiz
/// Game on it): its 24 icon (Sage-500), the name (C2 Sage-500) and the short
/// caption (C3 Grey-500), top-left on a Grey-50 card.
///
/// 193×101 on the 428 frame, radius 16, Sage-300 border. The content block
/// sits 17 from every side (16 plus the border the card draws over its
/// padding): the icon, 8, the 16 tall name, 5, the 14 tall caption, which makes
/// the 67 of the design. The right half holds the card art (the books, the
/// notes or the controller of frame 122) given as [art]; without it the card
/// is plain Grey-50. The text may run over the art, as it does in the
/// design.
///
/// The whole card is the tap target; a null [onTap] makes it static. The name
/// and the caption wrap at large text sizes and the card grows.
class PlayHubModeCard extends StatelessWidget {
  const PlayHubModeCard({
    super.key,
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
    this.art,
    this.artFit = BoxFit.cover,
    this.artAlignment = Alignment.centerRight,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback? onTap;

  /// Text-free card art; null shows the plain fill.
  final AppImage? art;

  /// How [art] fills the card, and where it sits: cover from the right, or
  /// [BoxFit.none] at its own size in a corner (the hub's cut art, D-37).
  final BoxFit artFit;
  final Alignment artAlignment;

  /// Card height in the design: 1 + 16 + 67 + 16 + 1.
  static const height = 101.0;

  static const iconSize = 24.0;

  /// The content starts 16 in from the card's edge, plus the 1 the border
  /// covers ([IllustratedCard] draws it over the padding).
  static const _inset = AppSpacing.md + IllustratedCard.borderWidth;

  /// Space between the icon and the name (spec "Frame 1154": gap 8).
  static const _iconGap = AppSpacing.xs;

  /// Space between the name and the caption (spec "Frame 1161": gap 5).
  static const _captionGap = 5.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppSemanticColors.fixedLight;
    return Semantics(
      button: onTap != null,
      label: '$label, $caption',
      excludeSemantics: true,
      onTap: onTap,
      child: IllustratedCard(
        art: art,
        artFit: artFit,
        artAlignment: artAlignment,
        color: colors.surfaceLightGrey,
        borderColor: AppColors.sage300.fixedLight,
        minHeight: height,
        padding: const EdgeInsets.all(_inset),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: iconSize, color: colors.iconSecondaryAccent),
            const SizedBox(height: _iconGap),
            Text(
              label,
              style: AppTypography.c2.copyWith(
                color: colors.textSecondaryAccent,
              ),
            ),
            const SizedBox(height: _captionGap),
            Text(
              caption,
              style: AppTypography.c3.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
