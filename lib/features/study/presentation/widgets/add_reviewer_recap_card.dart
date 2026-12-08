import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/selection/app_radio.dart';
import '../../../../core/widgets/selection/app_toggle.dart';
import '../../application/add_reviewer_controller.dart';

/// The "Just had class?" card of Add reviewer (frame 86): a Sky-50 card
/// (Sky-100 outline, radius 16, padding 16, 16 between its parts) with a
/// zap icon, "Just had class?" (S1) and "Create a 5-question recap quiz from
/// today's notes." (C1 grey) beside a Plume toggle, a Sage-100 line under that
/// row, then "When would you like to review?" (B2) over two Sky-700 radios,
/// "Right after creating" and "Save quiz for later".
///
/// The toggle and the radios only report what the student chose
/// ([onRecapChanged], [onTimingChanged]); nothing acts on them until the AI
/// phases (GAP-31). The radios stay active with the toggle off: the design
/// shows no disabled state.
class AddReviewerRecapCard extends StatelessWidget {
  const AddReviewerRecapCard({
    super.key,
    required this.recapQuiz,
    required this.timing,
    required this.onRecapChanged,
    required this.onTimingChanged,
  });

  /// The 48 square slot of the zap icon and its 24 glyph.
  static const leadingSlot = 48.0;
  static const iconSize = 24.0;

  /// Gap between the icon slot and the text.
  static const leadingGap = 10.0;

  /// Gap between the text and the toggle.
  static const toggleGap = 14.0;

  final bool recapQuiz;
  final ReviewTiming timing;
  final ValueChanged<bool> onRecapChanged;
  final ValueChanged<ReviewTiming> onTimingChanged;

  static const title = 'Just had class?';
  static const description =
      "Create a 5-question recap quiz from today's notes.";
  static const question = 'When would you like to review?';
  static const rightAfterLabel = 'Right after creating';
  static const laterLabel = 'Save quiz for later';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      color: AppColors.sky50,
      borderColor: AppColors.sky100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A Container, so the line takes layout space under the 8, as in
          // Figma (77 = 68 + 8 + 1).
          Container(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.sage100)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    // The icon is level with the title, not centred on the
                    // text (spec 86, "Frame 1155").
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox.square(
                        dimension: leadingSlot,
                        child: Center(
                          child: Icon(
                            AppIcons.zap,
                            size: iconSize,
                            color: AppColors.sky700,
                          ),
                        ),
                      ),
                      const SizedBox(width: leadingGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: AppTypography.s1.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xxs,
                              ),
                              child: Text(
                                description,
                                style: AppTypography.c1.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: toggleGap),
                AppToggle(
                  value: recapQuiz,
                  onChanged: onRecapChanged,
                  semanticLabel: 'Recap quiz',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            question,
            style: AppTypography.b2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          AppRadio<ReviewTiming>(
            value: ReviewTiming.rightAfterCreating,
            groupValue: timing,
            onChanged: onTimingChanged,
            label: rightAfterLabel,
            activeColor: AppColors.sky700,
          ),
          const SizedBox(height: AppSpacing.md),
          AppRadio<ReviewTiming>(
            value: ReviewTiming.later,
            groupValue: timing,
            onChanged: onTimingChanged,
            label: laterLabel,
            activeColor: AppColors.sky700,
          ),
        ],
      ),
    );
  }
}
