import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/illustrated_card.dart';

/// The "Create something new" card at the top of My Materials (frame 92,
/// "Frame 1182"): the title, "Turn your notes into study tools." and the
/// "+ Create material" button.
///
/// 402×130 on the 428 frame, Plume-300 fill and border, radius 16. The copy
/// block sits 16 from the card's outer edge (the card's padding: Figma's stroke
/// is not laid out, and [IllustratedCard] draws its border over the padding the
/// same way) and is 208 wide, so it stops short of Ollie, who stands on the
/// right. The card art is Ollie with a graduation cap
/// ([AppImages.studyCreateSomethingNew]) over the Plume-300 fill: as wide as
/// the card at 428, cropped on both sides on a narrower card (centred, D-24)
/// so Ollie stays off the copy. The button is a Plume button (INC-12).
class MaterialsHeroCard extends StatelessWidget {
  const MaterialsHeroCard({super.key, required this.onCreate});

  /// Called by "+ Create material".
  final VoidCallback onCreate;

  /// Card height in the design.
  static const height = 130.0;

  /// Width of the title block (spec 92, "Frame 1134").
  static const textWidth = 208.0;

  /// Where a narrower card crops the art: a fifth of the cut on the left, the
  /// rest on the right (D-24).
  static const _artAlignment = Alignment(-0.6, 0);

  /// Gap between the title block and the button (spec 92, "Frame 1149").
  static const _rowGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final ink = AppSemanticColors.fixedLight.textPrimary;
    return IllustratedCard(
      art: AppImages.studyCreateSomethingNew,
      artAlignment: _artAlignment,
      color: AppColors.plume300.fixedLight,
      minHeight: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: textWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create something new',
                  style: AppTypography.b2.copyWith(color: ink),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Turn your notes into study tools.',
                  style: AppTypography.b3.copyWith(color: ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: _rowGap),
          AppButton(
            label: 'Create material',
            leadingIcon: AppIcons.plus,
            tone: AppButtonTone.plume,
            size: AppButtonSize.medium,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}
