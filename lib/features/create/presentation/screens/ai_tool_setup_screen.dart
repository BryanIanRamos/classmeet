import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/create.dart';
import '../../../profile/application/profile_providers.dart';
import '../../application/ai_tool_controller.dart';
import '../../application/quiz_draft_controller.dart';
import '../widgets/create_tool_route.dart';
import '../widgets/generation_interrupted_page.dart';

/// The copy of one AI tool's setup page.
final class AiToolCopy {
  const AiToolCopy({
    required this.title,
    required this.heading,
    required this.body,
    required this.settingLabel,
    required this.setting,
    required this.generateLabel,
  });

  /// The bar's title ("Create flashcards").
  final String title;

  /// The card's title.
  final String heading;
  final String body;

  /// The second row: what the tool makes ("Deck settings" / "10 cards ·
  /// English"). Fixed, as drawn (GAP-55).
  final String settingLabel;
  final String setting;
  final String generateLabel;

  /// CP4.
  static const flashcards = AiToolCopy(
    title: 'Create flashcards',
    heading: 'Create flashcards',
    body: 'Turn key terms from a reviewer into study cards.',
    settingLabel: 'Deck settings',
    setting: '10 cards · English',
    generateLabel: 'Generate flashcards',
  );

  /// CP6.
  static const visualSummary = AiToolCopy(
    title: 'Create visual summary',
    heading: 'Create a visual summary',
    body: 'Organize the main ideas from your reviewer as a mind map.',
    settingLabel: 'Output',
    setting: 'Mind map · English',
    generateLabel: 'Generate mind map',
  );

  /// CP8. The topic is fixed as drawn (GAP-55).
  static const stepByStep = AiToolCopy(
    title: 'Step-by-step explanation',
    heading: 'Explain a topic',
    body: 'Choose a topic from your material and break it into smaller steps.',
    settingLabel: 'Selected topic',
    setting: 'Input, processing, and output',
    generateLabel: 'Generate explanation',
  );

  /// CP9.
  static const readingSummary = AiToolCopy(
    title: 'Create reading summary',
    heading: 'Summarize a reading',
    body: 'Turn your reviewer into a short list of key points.',
    settingLabel: 'Length',
    setting: 'Short · Three key takeaways',
    generateLabel: 'Generate summary',
  );
}

/// The setup page of an AI tool of Create (v2 CP4 Flashcards, `/create/
/// flashcards`; CP6 Visual summary, `/create/visual`; CP8 Step-by-step
/// explanation, `/create/explain`; CP9 Reading summary, `/create/summary`):
/// what the Create sheet and screen open for the tool (GAP-14).
///
/// A status page: a Sage card ("AI CREATION · 1 TALON", or "· FREE TODAY"
/// for a free tool, the tool's title and line, the magic wand), then
/// "Source material" (the first reviewer, "ITE13 · Week 1: Computer
/// Basics"), the tool's setting row and "Cost" ("1 Talon · 24 available",
/// or "Free today"), and the Generate button pinned at the bottom.
///
/// Generate makes the result and opens it: "Flashcards ready" (CP5) and
/// "Visual summary ready" (CP7) are pushed, so Back returns here as the
/// prototype does; the worked example (CS11) and the summary (CS10) open in
/// the reviewer's reader, whose Back returns to the reader (INC-81). It
/// waits while a run goes. Without enough Talons it opens "Not enough
/// Talons" (CP11) instead; a failed run shows "Generation interrupted"
/// (CP10) in place of the page, whose Try again runs again and whose Edit
/// setup and Back (the bar's or the system's) return to the page. Without
/// reviewers the page says to add one first. The page loads under a loader;
/// a failed load retries.
class AiToolSetupScreen extends ConsumerWidget {
  const AiToolSetupScreen({super.key, required this.tool, required this.copy});

  final CreateTool tool;
  final AiToolCopy copy;

  static const sourceLabel = 'Source material';
  static const costLabel = 'Cost';
  static const freeToday = 'Free today';

  /// Without reviewers. Provisional.
  static const noSourceTitle = 'No reviewers yet';
  static const noSourceMessage = 'Add a reviewer to create from it.';

  /// "AI CREATION · 1 TALON", "AI CREATION · FREE TODAY".
  static String eyebrowOf(CreateTool tool) => switch (tool.talonCost) {
    final cost? => 'AI CREATION · ${countNoun(cost, 'talon').toUpperCase()}',
    null => 'AI CREATION · ${freeToday.toUpperCase()}',
  };

  /// "1 Talon · 24 available", "Free today".
  static String costOf(CreateTool tool, int talons) => switch (tool.talonCost) {
    final cost? => '${countNoun(cost, 'Talon')} · $talons available',
    null => freeToday,
  };

  /// "ITE13 · Week 1: Computer Basics", or the title alone without a class.
  static String sourceOf(QuizSource source) =>
      [?source.studyClass?.code, source.title].join(' · ');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.create);
    }
  }

  Future<void> _generate(
    BuildContext context,
    WidgetRef ref,
    String sourceId,
  ) async {
    final id = await ref
        .read(aiToolControllerProvider(tool).notifier)
        .generate(sourceId);
    if (id == null || !context.mounted) return;
    switch (tool) {
      case CreateTool.flashcards:
        await context.push<void>(Routes.flashcardsReady(id));
      case CreateTool.visualSummaries:
        await context.push<void>(Routes.visualSummaryReady(id));
      case CreateTool.stepByStep:
        context.go(Routes.readerExample(id));
      case CreateTool.readingSummaries:
        context.go(Routes.readerSummary(id));
      case CreateTool.quizzes ||
          CreateTool.manualQuiz ||
          CreateTool.manualReviewer:
        break;
    }
  }

  Future<void> _short(BuildContext context, WidgetRef ref) async {
    await context.push<void>(Routes.talonsShort(createToolRoute(tool)));
    // Talons may have been earned meanwhile.
    if (context.mounted) ref.invalidate(walletProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(aiToolSetupProvider);
    final run = ref.watch(aiToolControllerProvider(tool));
    final controller = ref.read(aiToolControllerProvider(tool).notifier);
    final card = AppStatusCard(
      eyebrow: eyebrowOf(tool),
      title: copy.heading,
      body: copy.body,
      icon: AppIcons.wandSparkles,
    );

    final List<Widget> children;
    VoidCallback? onGenerate;
    if (setup.value case (:final source, :final talons)) {
      final short = talons < (tool.talonCost ?? 0);
      if (source == null) {
        children = const [
          EmptyState(title: noSourceTitle, message: noSourceMessage),
        ];
      } else {
        if (run.failed) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) controller.dismissFailure();
            },
            child: GenerationInterruptedPage(
              tool: tool,
              sourceTitle: source.title,
              settings: copy.setting,
              onTryAgain: () => _generate(context, ref, source.id),
              onEditSetup: controller.dismissFailure,
            ),
          );
        }
        if (!run.running) {
          onGenerate = short
              ? () => _short(context, ref)
              : () => _generate(context, ref, source.id);
        }
        children = [
          AppInfoRow(title: sourceLabel, caption: sourceOf(source)),
          AppInfoRow(title: copy.settingLabel, caption: copy.setting),
          AppInfoRow(title: costLabel, caption: costOf(tool, talons)),
        ];
      }
    } else if (setup.hasError && !setup.isLoading) {
      children = [
        ErrorState(onRetry: () => ref.invalidate(aiToolSetupProvider)),
      ];
    } else {
      children = const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }

    return StatusScaffold(
      title: copy.title,
      onBack: () => _back(context),
      card: card,
      primaryLabel: copy.generateLabel,
      onPrimary: onGenerate,
      children: children,
    );
  }
}
