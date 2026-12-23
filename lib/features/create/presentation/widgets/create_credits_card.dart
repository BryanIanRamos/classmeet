import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// "Your talon credits" under the header of the Create screen (frame 121,
/// "Frame 1173"): a note on what talons buy, on Sky-50 with radius 16 and 16
/// of padding.
///
/// The title is C1 and the body C3, both Sky-900, 8 apart. The body's last
/// words are cut off in the spec ("…Costs are shown before crea…"); the
/// frame image shows the whole sentence, which is used here. The card is
/// static.
class CreateCreditsCard extends StatelessWidget {
  const CreateCreditsCard({super.key});

  static const title = 'Your talon credits';
  static const body =
      'Talons are used for eligible AI-generated materials. Costs are shown '
      "before creation. Manual tools don't use talon credits.";

  /// Space between the title and the body (spec "Frame 1188": gap 8).
  static const _gap = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.sky50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTypography.c1.copyWith(color: AppColors.sky900),
            ),
            const SizedBox(height: _gap),
            Text(
              body,
              style: AppTypography.c3.copyWith(color: AppColors.sky900),
            ),
          ],
        ),
      ),
    );
  }
}
