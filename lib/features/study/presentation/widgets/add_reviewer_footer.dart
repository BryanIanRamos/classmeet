import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';

/// The pinned bottom of Add reviewer (frame 86, "Frame 17"): the large Sage
/// "Continue" button and, under it, "Select or import notes to continue".
///
/// The button is 28 from the screen edges (the page's 16 plus the frame's 12)
/// with 12 above it. The note is C1 grey, centred, 8 below; it shows while
/// [showHint] is set (no finished file yet, or one still going up). Below the
/// block come the 12 of the frame, the space the design gives its home
/// indicator (the bottom safe-area inset) and 32 more (a 16 gap and the
/// page's 16). A null [onContinue] disables the button. [failed] shows an
/// error notice above the button (provisional, GAP-21): the reviewer could not
/// be created and Continue tries again.
class AddReviewerFooter extends StatelessWidget {
  const AddReviewerFooter({
    super.key,
    required this.onContinue,
    this.showHint = false,
    this.failed = false,
  });

  /// Side inset: the page's 16 and the frame's 12.
  static const sideInset = AppSpacing.md + AppSpacing.sm;

  /// Space below the block, above the safe-area inset.
  static const bottomGap = AppSpacing.md + AppSpacing.md;

  static const label = 'Continue';
  static const hint = 'Select or import notes to continue';
  static const failedTitle = "Couldn't create your reviewer";
  static const failedMessage = 'Please check your connection and try again.';

  final VoidCallback? onContinue;
  final bool showHint;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: colors.surfaceWhite,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          sideInset,
          AppSpacing.sm,
          sideInset,
          AppSpacing.sm + bottomGap + safeBottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (failed) ...[
              const AppAlert(
                title: failedTitle,
                message: failedMessage,
                tone: AppAlertTone.error,
                icon: AppIcons.circleX,
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            AppButton(label: label, onPressed: onContinue, expand: true),
            if (showHint) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
