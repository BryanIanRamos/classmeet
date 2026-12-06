import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';

/// The review of an assigned quiz before it is submitted (v2 AQ3, "Review
/// attempt"), once every question has an answer.
///
/// A Sage card ("ASSIGNED QUIZ · PREVIEW", "Review your attempt", "You
/// answered 2 of 2 sample questions. Submit to see the confirmation.", the
/// wand glyph), a row for the quiz (its title, "ITE13 · 2 sample
/// questions"), a row "Before you submit" (this is a demo), and two buttons:
/// "Submit sample attempt" and "Review from question 1". While the attempt
/// is being submitted the first waits; a failed submit puts a notice under
/// the rows, and the button tries again.
///
/// The copy is the demo's (every assigned quiz is the sample one until the
/// backend, INC-69).
class AssignedReview extends StatelessWidget {
  const AssignedReview({
    super.key,
    required this.quizTitle,
    required this.classCode,
    required this.answered,
    required this.total,
    required this.onBack,
    required this.onSubmit,
    required this.onReviewFromStart,
    this.submitting = false,
    this.submitFailed = false,
  });

  final String quizTitle;
  final String classCode;
  final int answered;
  final int total;
  final VoidCallback onBack;
  final VoidCallback onSubmit;
  final VoidCallback onReviewFromStart;
  final bool submitting;
  final bool submitFailed;

  static const title = 'Review attempt';
  static const eyebrow = 'ASSIGNED QUIZ · PREVIEW';
  static const headline = 'Review your attempt';
  static const demoTitle = 'Before you submit';
  static const demoCaption =
      'This is a demo. Nothing is sent to your instructor.';
  static const submitLabel = 'Submit sample attempt';
  static const reviewLabel = 'Review from question 1';

  /// After a failed submit. Provisional (GAP-46).
  static const failureTitle = "Couldn't submit the attempt";
  static const failureMessage = 'Check your connection and try again.';

  /// "You answered 2 of 2 sample questions. Submit to see the confirmation."
  static String bodyOf(int answered, int total) =>
      'You answered $answered of ${countNoun(total, 'sample question')}. '
      'Submit to see the confirmation.';

  /// "ITE13 · 2 sample questions".
  static String quizCaptionOf(String classCode, int total) =>
      '$classCode · ${countNoun(total, 'sample question')}';

  @override
  Widget build(BuildContext context) {
    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: headline,
        body: bodyOf(answered, total),
        icon: AppIcons.wandSparkles,
      ),
      primaryLabel: submitLabel,
      onPrimary: submitting ? null : onSubmit,
      secondaryLabel: reviewLabel,
      onSecondary: submitting ? null : onReviewFromStart,
      children: [
        AppInfoRow(title: quizTitle, caption: quizCaptionOf(classCode, total)),
        const AppInfoRow(title: demoTitle, caption: demoCaption),
        if (submitFailed)
          const AppAlert(
            title: failureTitle,
            message: failureMessage,
            tone: AppAlertTone.error,
            icon: AppIcons.circleX,
          ),
      ],
    );
  }
}
