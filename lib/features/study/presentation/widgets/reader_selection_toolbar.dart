import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/reader.dart';

/// The bar over a picked sentence in the reader (frame 87, "Frame 1239"):
/// Explain, Example, Quiz me and Highlight.
///
/// A Sage-500 strip, radius 6 and 26 tall, that hugs its four C3 white labels
/// (6 above and below, 10 left and right of each, 4 between buttons). It sits
/// in the text column, 4 above the sentence it acts on, left aligned; when
/// its labels are wider than the column (large text) it scrolls sideways.
class ReaderSelectionToolbar extends StatelessWidget {
  const ReaderSelectionToolbar({super.key, required this.onAction});

  /// Called with the button that was tapped.
  final ValueChanged<ExplainAction> onAction;

  /// Corner radius of the strip.
  static const radius = 6.0;

  /// Space between two buttons.
  static const buttonGap = AppSpacing.xxs;

  /// Padding around each label.
  static const buttonPadding = EdgeInsets.symmetric(
    vertical: 6,
    horizontal: 10,
  );

  @override
  Widget build(BuildContext context) {
    // Scrolls sideways if the labels outgrow the column (large text).
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Material(
        color: AppColors.sage500,
        borderRadius: const BorderRadius.all(Radius.circular(radius)),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in ExplainAction.values) ...[
              if (action.index > 0) const SizedBox(width: buttonGap),
              Semantics(
                button: true,
                child: InkWell(
                  key: ValueKey('reader-toolbar-${action.name}'),
                  onTap: () => onAction(action),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: AppColors.sage700,
                  child: Padding(
                    padding: buttonPadding,
                    child: Text(
                      action.label,
                      style: AppTypography.c3.copyWith(color: AppColors.onFill),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
