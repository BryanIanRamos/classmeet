import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/weekly_survey_controller.dart';

/// The sent weekly survey (v2 AH8; replaces the provisional result sheet of
/// GAP-26): a Talon card ("SURVEY SUBMITTED", "Thanks for checking in", the
/// trophy glyph) saying what the survey earned, a "+25 study points" /
/// "Added to your rewards" row, and "Back to quests" ([onDone]).
///
/// The study points come from the [result], not the design's 2 Talons (INC-5;
/// Talons are paid only, D-33). When this
/// week's were already taken, the body says so and the row reads "No new
/// Talons" (provisional, GAP-49).
class SurveyDonePage extends StatelessWidget {
  const SurveyDonePage({
    super.key,
    required this.result,
    required this.onBack,
    required this.onDone,
  });

  final WeeklySurveyResult result;
  final VoidCallback onBack;
  final VoidCallback onDone;

  static const title = 'Weekly survey';
  static const eyebrow = 'SURVEY SUBMITTED';
  static const heading = 'Thanks for checking in';
  static const doneLabel = 'Back to quests';
  static const addedCaption = 'Added to your rewards';

  /// The row when this week's study points were taken before. Provisional.
  static const noTalonsTitle = 'No new study points';
  static const alreadyCaption = 'This week’s were already added';

  static const _thanks = 'Your feedback helps improve ClassMeet.';

  /// "… You earned 25 study points for completing this survey.", or that this
  /// week's were already earned.
  static String bodyOf(WeeklySurveyResult result) => result.earnedStudyPoints
      ? '$_thanks You earned ${countNoun(result.studyPointsEarned, 'study point')} '
            'for completing this survey.'
      : '$_thanks You already earned this week’s study points.';

  @override
  Widget build(BuildContext context) {
    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: heading,
        body: bodyOf(result),
        icon: AppIcons.trophy,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: doneLabel,
      onPrimary: onDone,
      children: [
        if (result.earnedStudyPoints)
          AppInfoRow(
            title: '+${countNoun(result.studyPointsEarned, 'study point')}',
            caption: addedCaption,
          )
        else
          const AppInfoRow(title: noTalonsTitle, caption: alreadyCaption),
      ],
    );
  }
}
