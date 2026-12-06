import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';

/// The end of an assigned quiz (v2 AQ4, "Submission"): the attempt is in,
/// with no grade and no answers shown.
///
/// A Sage card ("ASSIGNED QUIZ · PREVIEW", "Sample attempt submitted", "You
/// finished the assigned quiz demo. Nothing was sent to your instructor.",
/// the wand glyph), a row for the quiz (its title, "2 sample answers · No
/// grade recorded"), a row "Answer review" (answers unlock after the due
/// date), and "Back to Class Quizzes" pinned at the bottom. The class's
/// quizzes (CF4) come with Phase 20: until then the button goes back like
/// Back (INC-69).
class AssignedResults extends StatelessWidget {
  const AssignedResults({
    super.key,
    required this.quizTitle,
    required this.answerCount,
    required this.onBack,
    required this.onBackToClassQuizzes,
  });

  final String quizTitle;
  final int answerCount;
  final VoidCallback onBack;
  final VoidCallback onBackToClassQuizzes;

  static const title = 'Submission';
  static const eyebrow = 'ASSIGNED QUIZ · PREVIEW';
  static const headline = 'Sample attempt submitted';
  static const body =
      'You finished the assigned quiz demo. Nothing was sent to your '
      'instructor.';
  static const reviewTitle = 'Answer review';
  static const reviewCaption =
      'On a real attempt, answers and comments unlock after the due date.';
  static const classQuizzesLabel = 'Back to Class Quizzes';

  /// "2 sample answers · No grade recorded".
  static String answersOf(int count) =>
      '${countNoun(count, 'sample answer')} · No grade recorded';

  @override
  Widget build(BuildContext context) {
    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: const AppStatusCard(
        eyebrow: eyebrow,
        title: headline,
        body: body,
        icon: AppIcons.wandSparkles,
      ),
      primaryLabel: classQuizzesLabel,
      onPrimary: onBackToClassQuizzes,
      children: [
        AppInfoRow(title: quizTitle, caption: answersOf(answerCount)),
        const AppInfoRow(title: reviewTitle, caption: reviewCaption),
      ],
    );
  }
}
