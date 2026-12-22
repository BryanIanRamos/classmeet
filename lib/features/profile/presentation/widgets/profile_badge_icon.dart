import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/profile.dart';

/// A badge's medal (PP1): its glyph in a circle, Plume on Talon-50 when
/// earned, Grey-400 on Grey-50 when not yet.
class ProfileBadgeIcon extends StatelessWidget {
  const ProfileBadgeIcon({super.key, required this.badge});

  final ProfileBadge badge;

  /// The circle and the glyph (PP1).
  static const size = 48.0;
  static const iconSize = 24.0;

  /// The glyph of a badge of [kind].
  static IconData iconOf(BadgeKind kind) => switch (kind) {
    BadgeKind.comeback => AppIcons.trophy,
    BadgeKind.helper => AppIcons.heart,
    BadgeKind.examReady => AppIcons.graduationCap,
    BadgeKind.mistakeFixer => AppIcons.circleCheck,
  };

  @override
  Widget build(BuildContext context) {
    final earned = badge.earned;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: earned ? AppColors.talon50 : AppColors.grey50,
        shape: BoxShape.circle,
      ),
      child: Icon(
        iconOf(badge.kind),
        size: iconSize,
        color: earned ? AppColors.plume500 : AppColors.grey400,
      ),
    );
  }
}
