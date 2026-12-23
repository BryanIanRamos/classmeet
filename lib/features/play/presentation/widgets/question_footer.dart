import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';

/// The pinned bottom of a question (frames 124-126, "Frame 17"): the large
/// Sage button, "Check answer", "Next question" or "Finish quiz", full width,
/// with an error notice above it when saving failed ([failure]).
///
/// 28 from the screen edges (the page's 16 and the frame's 12), 12 above the
/// button, and 12 plus the bottom safe-area inset (the design's home indicator)
/// plus the page's 16 below it. A null [onPressed] disables the button, in
/// the v2 quiz's light look: Grey-50 with a grey label (QS1, GQ, RQ1, AQ1).
class QuestionFooter extends StatelessWidget {
  const QuestionFooter({
    super.key,
    required this.label,
    required this.onPressed,
    this.failure,
  });

  final String label;
  final VoidCallback? onPressed;

  /// The title of the notice above the button, e.g. "Couldn't check your
  /// answer"; no notice when null. The same button tries again.
  final String? failure;

  /// Side inset of the button: the page's 16 plus the frame's 12.
  static const inset = AppSpacing.md + AppSpacing.sm;

  static const failureMessage = 'Please check your connection and try again.';

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final failure = this.failure;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        inset,
        AppSpacing.sm,
        inset,
        AppSpacing.sm + safeBottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failure != null) ...[
            AppAlert(
              title: failure,
              message: failureMessage,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          AppButton(
            label: label,
            onPressed: onPressed,
            expand: true,
            disabledLook: AppButtonDisabledLook.light,
          ),
        ],
      ),
    );
  }
}
