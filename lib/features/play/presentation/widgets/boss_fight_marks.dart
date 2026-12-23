import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// The glyph of the spell an enemy casts next, in a white bubble.
class BossFightIntentBubble extends StatelessWidget {
  const BossFightIntentBubble({super.key, required this.glyph});

  final IconData glyph;

  static const size = 28.0;
  static const glyphSize = 16.0;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.white,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.plume300),
    ),
    child: Icon(glyph, size: glyphSize, color: AppColors.plume500),
  );
}

/// The "−1" of a heart lost, rising and fading as [progress] goes from 0 to
/// 1. It sits above its place by a transform, so it takes no layout.
class BossFightDamage extends StatelessWidget {
  const BossFightDamage({super.key, required this.progress});

  final double progress;

  static const text = '−1';

  /// How high it rises.
  static const rise = AppSpacing.xl;

  /// A white glow, so it reads over a dark cap.
  static const halo = 3.0;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(0, -rise * progress),
    child: Opacity(
      opacity: 1 - progress,
      child: Text(
        text,
        style: AppTypography.s1.copyWith(
          color: AppColors.ember700,
          shadows: const [Shadow(color: AppColors.white, blurRadius: halo)],
        ),
      ),
    ),
  );
}
