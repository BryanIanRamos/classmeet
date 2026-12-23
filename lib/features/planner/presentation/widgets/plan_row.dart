import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// A planner row (AP6 "LF/List Row"): a 44 Sage-100 tile with a Plume
/// glyph, the title over a subtitle, and a chevron when it opens something.
///
/// Feature-local: the DS list row pads its content 12/16 and sets a 40 slot,
/// while AP6's rows sit flush with a 44 tile. Title S2 (drawn 15/600),
/// subtitle B3 (13/400) Grey-500, chevron 20 Grey-300, 8 above and below,
/// tile radius 12 (drawn 10).
class PlanRow extends StatelessWidget {
  const PlanRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.subtitleLines = 1,
  });

  static const tileSize = 44.0;
  static const iconSize = 24.0;
  static const chevronSize = 20.0;

  final IconData icon;
  final String title;
  final String subtitle;

  /// How many lines the subtitle may take before it is cut (a shared work's
  /// counts sit on a second line, D-43).
  final int subtitleLines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: onTap != null,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: AppColors.grey50,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Container(
                width: tileSize,
                height: tileSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(icon, size: iconSize, color: AppColors.plume500),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.s2.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: subtitleLines,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.b3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  AppIcons.chevronRight,
                  size: chevronSize,
                  color: AppColors.grey300,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
