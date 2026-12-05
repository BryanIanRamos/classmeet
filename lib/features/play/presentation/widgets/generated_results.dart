import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';

/// The end of a generated quiz (v2 GQ28, "Quiz results"): a status page with
/// no score, since a generated quiz is practice.
///
/// A Sage card ("GENERATED QUIZ COMPLETE", the quiz's name, "You reached the
/// end of this 10-question practice quiz.", the magic-wand glyph), a row
/// "10 questions reviewed" over the questions' [source] ("Week 2 · Number
/// Systems"; the class code when they name none), a row "What next?", and
/// "Open Mistake Bank" pinned at the bottom.
///
/// The card names the quiz without its week ("Week 2: Number Systems Quiz" →
/// "Number Systems Quiz", as GQ28 does, INC-63).
class GeneratedResults extends StatelessWidget {
  const GeneratedResults({
    super.key,
    required this.quizTitle,
    required this.classCode,
    required this.questionCount,
    this.source,
    required this.onBack,
    required this.onOpenMistakeBank,
  });

  final String quizTitle;
  final String classCode;
  final int questionCount;
  final String? source;
  final VoidCallback onBack;
  final VoidCallback onOpenMistakeBank;

  static const title = 'Quiz results';
  static const eyebrow = 'GENERATED QUIZ COMPLETE';
  static const nextTitle = 'What next?';
  static const nextCaption =
      'Use your Mistake Bank to revisit concepts that need more practice.';
  static const mistakeBankLabel = 'Open Mistake Bank';

  /// The quiz's name without a leading week: "Number Systems Quiz".
  static String nameOf(String quizTitle) {
    final name = quizTitle.replaceFirst(RegExp(r'^Week \d+:\s*'), '');
    return name.isEmpty ? quizTitle : name;
  }

  /// "You reached the end of this 10-question practice quiz."
  static String bodyOf(int questionCount) =>
      'You reached the end of this $questionCount-question practice quiz.';

  /// "10 questions reviewed".
  static String reviewedOf(int questionCount) =>
      '${countNoun(questionCount, 'question')} reviewed';

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: nameOf(quizTitle),
        body: bodyOf(questionCount),
        icon: AppIcons.wandSparkles,
      ),
      primaryLabel: mistakeBankLabel,
      onPrimary: onOpenMistakeBank,
      children: [
        AppInfoRow(
          title: reviewedOf(questionCount),
          caption: source == null || source.trim().isEmpty ? classCode : source,
        ),
        const AppInfoRow(title: nextTitle, caption: nextCaption),
      ],
    );
  }
}
