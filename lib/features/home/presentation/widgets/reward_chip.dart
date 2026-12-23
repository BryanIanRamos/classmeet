import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/display/app_badge.dart';

/// The reward chip of a quest card (frame 14): "+25", the study points the
/// quest gives.
///
/// The Design System "Badge & Chip" in its Tiny size, so the geometry is
/// [AppBadgeSize.tiny]'s (24 tall, 8 each side, radius 8, Button/Tiny). Only
/// the colours are its own: the design's chips were Talon-300 with a
/// Talon-900 label, but quests pay study points, not Talons (D-33), so the
/// chip takes the Play hub's Study points colours, Sky-300 with a Sky-900
/// label. No [AppBadgeStyle] has those. Chips are not interactive.
///
/// [semanticLabel] replaces the text for screen readers, e.g. "+25 study
/// points" for the bare "+25".
class RewardChip extends StatelessWidget {
  const RewardChip({super.key, required this.label, this.semanticLabel});

  final String label;
  final String? semanticLabel;

  static const fill = AppColors.sky300;
  static const ink = AppColors.sky900;

  static const _size = AppBadgeSize.tiny;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _size.height,
      padding: EdgeInsets.symmetric(horizontal: _size.padding),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(_size.radius),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          semanticsLabel: semanticLabel,
          style: _size.textStyle.copyWith(color: ink),
        ),
      ),
    );
  }
}
