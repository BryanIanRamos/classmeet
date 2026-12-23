import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import 'question_footer.dart';

/// What a run says when the last heart is gone (GAP-18: the design has no
/// game-over state, so the look and the copy are provisional).
///
/// Built like the other answer sheets (129) and the end of the daily quiz: an
/// [AppSheet] without its grabber (the sheet cannot be dragged away), a 24
/// Ember heart beside the title (S1) and a grey line (B3), the explanation
/// (C1), and one Large "See results" button. [onContinue] ends the run; while
/// it is saved ([busy]) the button waits, and after a failure ([failed]) a
/// notice sits above it and the same button tries again.
class OutOfHeartsSheet extends StatelessWidget {
  const OutOfHeartsSheet({
    super.key,
    required this.onContinue,
    this.busy = false,
    this.failed = false,
  });

  final VoidCallback onContinue;
  final bool busy;
  final bool failed;

  static const title = 'Out of hearts';
  static const subtitle = 'That was your last heart.';
  static const message =
      'This run ends here. Your answers are saved, so you can see how you did.';
  static const continueLabel = 'See results';
  static const failedTitle = "Couldn't finish the quiz";

  /// Heading icon size, and the gap between it and the text (as 129).
  static const iconSize = 24.0;
  static const iconGap = 10.0;

  /// Gap between the heading and the message, and above the button's notice.
  static const gap = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppSheet(
      showGrabber: false,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failed) ...[
            const AppAlert(
              title: failedTitle,
              message: QuestionFooter.failureMessage,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            ),
            const SizedBox(height: gap),
          ],
          AppButton(
            label: continueLabel,
            expand: true,
            onPressed: busy ? null : onContinue,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.heart,
                size: iconSize,
                color: AppColors.ember300,
              ),
              const SizedBox(width: iconGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.c3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: gap),
          Text(
            message,
            style: AppTypography.c1.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}
