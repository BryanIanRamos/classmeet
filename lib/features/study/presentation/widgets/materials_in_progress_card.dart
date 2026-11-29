import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/material.dart';
import '../../../home/presentation/widgets/home_meta_line.dart';

/// A started, unfinished material under "In Progress" (frame 92, "Frame
/// 1149"): its document icon, the title, a progress bar with the percentage,
/// "1 module left · 40% read" and a round chevron button on the right.
///
/// 402×108 on the 428 frame: Grey-50 fill, Grey-300 border, radius 16, padding
/// 16. The icon sits in a 48 slot at the top and the chevron button is
/// centred, 16 from the text. The whole card is the tap target; the chevron
/// only draws the affordance.
///
/// The bar follows the data: 40% fills two of its five segments. (Figma's bar
/// shows about 31%: its instance was not resized to the 216 wide track.)
class MaterialsInProgressCard extends StatelessWidget {
  const MaterialsInProgressCard({
    super.key,
    required this.material,
    required this.onTap,
  });

  final StudyMaterial material;
  final VoidCallback onTap;

  /// Width and height of the icon slot (spec 92, "Navbar Top (Left Item)").
  static const iconSlot = 48.0;

  /// Size of the icon and of the chevron.
  static const iconSize = 24.0;

  /// Gap between the icon slot and the text (spec 92, "Frame 1155": gap 10).
  static const _slotGap = 10.0;

  /// Width and height of the round chevron button.
  static const chevronButton = 40.0;

  /// Gap between the text and the chevron button (spec 92: gap 16).
  static const _buttonGap = AppSpacing.md;

  /// The bar of Home and Study is split into five segments.
  static const _segments = 5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final left = material.modulesLeft;
    final percent = (material.fraction * 100).round();
    return AppCard(
      onTap: onTap,
      semanticLabel: material.title,
      child: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox.square(
                  dimension: iconSlot,
                  child: Center(
                    child: Icon(
                      AppIcons.fileText,
                      size: iconSize,
                      color: colors.iconAccent,
                    ),
                  ),
                ),
                const SizedBox(width: _slotGap),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        material.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xxs,
                        ),
                        child: AppProgressBar(
                          value: material.fraction,
                          segments: _segments,
                          label: '$percent%',
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xxs,
                        ),
                        child: HomeMetaLine(
                          gap: HomeMetaLine.wideGap,
                          parts: [
                            TextSpan(text: '${countNoun(left, 'module')} left'),
                            TextSpan(text: '$percent% read'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: _buttonGap),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.xxl)),
            ),
            child: SizedBox.square(
              dimension: chevronButton,
              child: Center(
                child: Icon(
                  AppIcons.chevronRight,
                  size: iconSize,
                  color: colors.iconSecondaryAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
