import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';

/// What a Create tool makes, as "Generation interrupted" (CP10) and "Not
/// enough Talons" (CP11) name it: "quiz" as drawn, then "deck", "visual
/// summary", "explanation" and "summary" (provisional, INC-82).
String creationNounOf(CreateTool tool) => switch (tool) {
  CreateTool.quizzes || CreateTool.manualQuiz => 'quiz',
  CreateTool.flashcards => 'deck',
  CreateTool.visualSummaries => 'visual summary',
  CreateTool.stepByStep => 'explanation',
  CreateTool.readingSummaries => 'summary',
  CreateTool.manualReviewer => 'reviewer',
};

/// "Generation interrupted" (v2 CP10): what a failed AI run shows in place
/// of its page, the quiz's "Generating quiz" (117) or a tool's setup page.
///
/// A status page: a Talon card ("AI CREATION", "Couldn't generate your
/// quiz", "You haven't been charged. Your source and quiz settings are
/// still saved.", the warning triangle), one row with the source over the
/// settings ("Week 2: Number Systems" / "10 questions · Mixed difficulty"),
/// and "Try again" over "Edit setup" pinned at the bottom. Back does what
/// Edit setup does, as the prototype links it (both → 115 for the quiz).
class GenerationInterruptedPage extends StatelessWidget {
  const GenerationInterruptedPage({
    super.key,
    required this.tool,
    required this.sourceTitle,
    required this.settings,
    required this.onTryAgain,
    required this.onEditSetup,
  });

  final CreateTool tool;

  /// The row: the source's title over [settings].
  final String sourceTitle;
  final String settings;
  final VoidCallback onTryAgain;
  final VoidCallback onEditSetup;

  static const title = 'Generation interrupted';
  static const eyebrow = 'AI CREATION';
  static const tryAgainLabel = 'Try again';
  static const editSetupLabel = 'Edit setup';

  /// "Couldn't generate your quiz".
  static String headingOf(CreateTool tool) =>
      "Couldn't generate your ${creationNounOf(tool)}";

  /// "… Your source and quiz settings are still saved." The tools say
  /// "settings" alone.
  static String bodyOf(CreateTool tool) {
    final settings = tool == CreateTool.quizzes ? 'quiz settings' : 'settings';
    return "You haven't been charged. Your source and $settings are still "
        'saved.';
  }

  @override
  Widget build(BuildContext context) {
    return StatusScaffold(
      title: title,
      onBack: onEditSetup,
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: headingOf(tool),
        body: bodyOf(tool),
        icon: AppIcons.triangleAlert,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: tryAgainLabel,
      onPrimary: onTryAgain,
      secondaryLabel: editSetupLabel,
      onSecondary: onEditSetup,
      children: [AppInfoRow(title: sourceTitle, caption: settings)],
    );
  }
}
