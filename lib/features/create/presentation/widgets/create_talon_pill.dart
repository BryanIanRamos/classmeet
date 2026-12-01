import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// The talon balance pill at the top right of the Create screen (frame 121,
/// "Badge & Chip" 113 x 32): a coins icon, "24 talons" and an info icon, on
/// Talon-100 with radius 32 and 8 of padding and gap.
///
/// The coins icon is Talon-500, the text (C2) and the info icon are Talon-900.
/// Tapping it opens the talon credits ([onTap]). The pill is 32 tall as
/// drawn; its tap target is 48 tall, so it is easy to hit. It is not
/// [AppBadge]: that component has no 32 pill (its Small size pads 12 with
/// radius 8).
class CreateTalonPill extends StatelessWidget {
  const CreateTalonPill({super.key, required this.talons, required this.onTap});

  final int talons;
  final VoidCallback onTap;

  /// Height of the pill (spec: 32).
  static const height = 32.0;

  /// Height of the tap target around the pill.
  static const tapHeight = 48.0;

  /// Padding and gap inside the pill (spec: 8).
  static const padding = AppSpacing.xs;

  /// Size of the coins and info icons (spec: 16).
  static const iconSize = 16.0;

  /// What the pill reads: "24 talons".
  static String labelFor(int talons) => countNoun(talons, 'talon');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = labelFor(talons);
    return Semantics(
      button: true,
      label: '$label, talon credits',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: tapHeight,
          child: Center(
            child: DecoratedBox(
              key: const ValueKey('create-talon-pill'),
              decoration: const BoxDecoration(
                color: AppColors.talon100,
                borderRadius: BorderRadius.all(Radius.circular(AppRadii.xxl)),
              ),
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: padding),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.coins,
                        size: iconSize,
                        color: colors.iconWarning,
                      ),
                      const SizedBox(width: padding),
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: AppTypography.c2.copyWith(
                          color: AppColors.talon900,
                        ),
                      ),
                      const SizedBox(width: padding),
                      const Icon(
                        AppIcons.info,
                        size: iconSize,
                        color: AppColors.talon900,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
