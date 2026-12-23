import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/quiz.dart';

/// The end of mistake practice (v2 CP12, "Mistake practice complete"): a
/// status page with no score, since practice only moves the questions
/// towards mastery.
///
/// A Sprout card ("PRACTICE COMPLETE", "Good practice today", "You reviewed
/// one previously missed question. Keep practicing to master it.", the
/// circle-check glyph), a row per question reviewed (its answer, "Reviewed in
/// this session"), a row "Mastery rule", and "Back to Mistake Bank" pinned at
/// the bottom.
///
/// The design shows one question; the card's sentence for more is the
/// design's in the plural (INC-67).
class PracticeResults extends StatelessWidget {
  const PracticeResults({
    super.key,
    required this.questions,
    required this.onBack,
    required this.onBackToMistakeBank,
  });

  /// The questions reviewed, in the order they were asked.
  final List<Question> questions;
  final VoidCallback onBack;
  final VoidCallback onBackToMistakeBank;

  static const title = 'Mistake practice complete';
  static const eyebrow = 'PRACTICE COMPLETE';
  static const headline = 'Good practice today';
  static const reviewedCaption = 'Reviewed in this session';
  static const ruleTitle = 'Mastery rule';
  static const ruleCaption =
      'Answer a missed question correctly twice in a row to master it.';
  static const mistakeBankLabel = 'Back to Mistake Bank';

  /// "You reviewed one previously missed question. Keep practicing to master
  /// it.", or "You reviewed 3 previously missed questions. Keep practicing to
  /// master them."
  static String bodyOf(int count) => count == 1
      ? 'You reviewed one previously missed question. '
            'Keep practicing to master it.'
      : 'You reviewed $count previously missed questions. '
            'Keep practicing to master them.';

  /// What a question's row is titled: its answer ("Random Access Memory"),
  /// or its prompt when it has no answer to show.
  static String answerOf(Question question) {
    final i = question.correctIndex;
    final answer = i >= 0 && i < question.options.length
        ? question.options[i].trim()
        : '';
    return answer.isEmpty ? question.prompt : answer;
  }

  @override
  Widget build(BuildContext context) {
    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: headline,
        body: bodyOf(questions.length),
        icon: AppIcons.circleCheck,
        tone: AppStatusTone.sprout,
      ),
      primaryLabel: mistakeBankLabel,
      onPrimary: onBackToMistakeBank,
      children: [
        for (final question in questions)
          AppInfoRow(title: answerOf(question), caption: reviewedCaption),
        const AppInfoRow(title: ruleTitle, caption: ruleCaption),
      ],
    );
  }
}
