import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/selection/app_checkbox.dart';
import '../../../../core/widgets/selection/app_radio.dart';

/// How a [QuizOptionCard] chooses.
enum QuizOptionKind {
  /// One of a group (114 source material).
  radio,

  /// Any of a group (115 question types).
  checkbox,
}

/// An option row of the quiz wizard (frames 114 and 115): a radio or a
/// checkbox, 16, and a B1 label in a card with a 1 Sage-500 outline laid out
/// outside its padding 12 (Figma "(in layout)"), radius 16. Chosen it is
/// Sage-50, otherwise Grey-50.
///
/// 50 tall for one line in both states: Figma's checked box is 27 wide (its
/// outline is laid out), which makes those cards 53; kept at 24 here, so
/// choosing never moves the list. Long labels wrap, the control stays on the
/// first line. The whole card is the tap target.
class QuizOptionCard extends StatelessWidget {
  const QuizOptionCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.kind = QuizOptionKind.radio,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final QuizOptionKind kind;

  static const borderWidth = 1.0;

  /// Gap between the control and the label (spec "Radio + Text" gap 16).
  static const labelGap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: selected,
      inMutuallyExclusiveGroup: kind == QuizOptionKind.radio,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? AppColors.sage50 : AppColors.grey50,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
            border: Border.all(color: AppColors.sage500),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm + borderWidth),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drawn only: the card takes the taps.
                IgnorePointer(
                  child: ExcludeFocus(
                    child: switch (kind) {
                      QuizOptionKind.radio => AppRadio<bool>(
                        value: true,
                        groupValue: selected,
                        onChanged: (_) {},
                      ),
                      QuizOptionKind.checkbox => AppCheckbox(
                        value: selected,
                        onChanged: (_) {},
                      ),
                    },
                  ),
                ),
                const SizedBox(width: labelGap),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.b1.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
