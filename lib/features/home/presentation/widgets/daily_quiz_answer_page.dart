import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/daily_quiz_controller.dart';
import 'daily_quiz_question_view.dart';

/// The answer page of the daily quiz (v2 AH5, AH7; replaces the feedback and
/// result sheet of GAP-26): what "Check answer" opens for the question of
/// [state].
///
/// A Talon card ("QUESTION 2 OF 5", the question's topic, its explanation,
/// the trophy glyph), a "Correct answer" row ("A. RA 10173 · Data Privacy
/// Act of 2012") and, after a wrong pick, a "Your answer" row (not drawn:
/// the design shows only the right answer, INC-74). "Continue to Question 3"
/// moves on ([onContinue]).
///
/// The last question's page also reports the recorded quiz: while it is
/// saved "Back to quests" waits; then a row gives the score and the study
/// points ("Quiz complete · 4 of 5 right" over "+25 study points added to
/// your rewards"; the design's Talons became study points, D-33,
/// or that today's were already earned; provisional, GAP-49), and "Back to
/// quests" leaves ([onDone]). A failed save shows an error notice and "Try
/// again" ([onRetry]).
class DailyQuizAnswerPage extends StatelessWidget {
  const DailyQuizAnswerPage({
    super.key,
    required this.state,
    required this.onBack,
    required this.onContinue,
    required this.onRetry,
    required this.onDone,
  });

  final DailyQuizState state;
  final VoidCallback onBack;
  final VoidCallback onContinue;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  static const title = 'Daily knowledge quiz';
  static const correctLabel = 'Correct answer';
  static const yourAnswerLabel = 'Your answer';
  static const doneLabel = 'Back to quests';
  static const retryLabel = 'Try again';
  static const failureTitle = 'Could not finish the quiz';
  static const failureMessage = 'Something went wrong. Please try again.';

  /// The heading when a question has neither a topic nor a category.
  static const fallbackHeading = 'The answer';

  /// Caption of the result row when today's study points were taken before.
  static const alreadyEarned = 'Today’s study points were already earned';

  /// "QUESTION 2 OF 5".
  static String eyebrowOf(int number, int total) =>
      'QUESTION $number OF $total';

  /// "Continue to Question 3".
  static String continueLabelOf(int next) => 'Continue to Question $next';

  /// "Quiz complete · 4 of 5 right".
  static String resultTitleOf(DailyQuizResult result) =>
      'Quiz complete · ${result.correct} of ${result.total} right';

  /// "+25 study points added to your rewards", or [alreadyEarned].
  static String resultCaptionOf(DailyQuizResult result) =>
      result.earnedStudyPoints
      ? '+${countNoun(result.studyPointsEarned, 'study point')} added to your '
            'rewards'
      : alreadyEarned;

  @override
  Widget build(BuildContext context) {
    final question = state.question;
    final selected = state.selected;
    final result = state.result;

    final String label;
    final VoidCallback? onPressed;
    if (!state.isLast) {
      label = continueLabelOf(state.number + 1);
      onPressed = onContinue;
    } else if (state.finishFailed) {
      label = retryLabel;
      onPressed = onRetry;
    } else {
      label = doneLabel;
      onPressed = result == null ? null : onDone;
    }

    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: AppStatusCard(
        eyebrow: eyebrowOf(state.number, state.questions.length),
        title: question.topic ?? question.category ?? fallbackHeading,
        body: question.explanation,
        icon: AppIcons.trophy,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: label,
      onPrimary: onPressed,
      children: [
        AppInfoRow(
          title: correctLabel,
          caption: DailyQuizQuestionView.optionLabel(
            question.correctIndex,
            question.options[question.correctIndex],
          ),
        ),
        if (selected != null && !state.isCorrect)
          AppInfoRow(
            title: yourAnswerLabel,
            caption: DailyQuizQuestionView.optionLabel(
              selected,
              question.options[selected],
            ),
          ),
        if (result != null)
          AppInfoRow(
            title: resultTitleOf(result),
            caption: resultCaptionOf(result),
          ),
        if (state.finishFailed)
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
