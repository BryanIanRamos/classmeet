import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';

/// The two buttons under the results (frame 132, "Frame 1244"): the outline
/// "Review missed" and the filled "Done", side by side, 12 apart, sharing the
/// width.
///
/// Where "Review missed" does not fit in half the width (a narrow screen with
/// large text) the buttons are stacked, 12 apart, in the same order, so a label
/// is never cut.
class ResultsActions extends StatelessWidget {
  const ResultsActions({
    super.key,
    required this.onReviewMissed,
    required this.onDone,
  });

  final VoidCallback onReviewMissed;
  final VoidCallback onDone;

  static const reviewLabel = 'Review missed';
  static const doneLabel = 'Done';

  /// Space between the buttons (spec "Frame 1244": gap 12).
  static const gap = AppSpacing.sm;

  /// Room a [AppButton.expand]ed button needs around its label: the label's
  /// padding and the button's, at both sides.
  static const _labelRoom =
      2 * (AppButton.labelPadding + AppButton.expandedPadding);

  /// The widest label, in the Large button's type and the system text size.
  static double _labelWidth(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: reviewLabel, style: AppButtonSize.large.textStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final review = AppButton(
      label: reviewLabel,
      style: AppButtonStyle.outline,
      expand: true,
      onPressed: onReviewMissed,
    );
    final done = AppButton(label: doneLabel, expand: true, onPressed: onDone);
    final labelWidth = _labelWidth(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gap) / 2;
        if (labelWidth + _labelRoom <= half) {
          return Row(
            children: [
              Expanded(child: review),
              const SizedBox(width: gap),
              Expanded(child: done),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            review,
            const SizedBox(height: gap),
            done,
          ],
        );
      },
    );
  }
}
