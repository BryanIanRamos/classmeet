import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/flashcard.dart';
import '../../../../data/models/material.dart';
import '../../application/ai_tool_controller.dart';

/// "Flashcards ready" (v2 CP5, `/create/flashcards/ready/:deckId`): what
/// "Generate flashcards" (CP4) opens once the deck is made.
///
/// A status page: a Sprout card ("COMPUTER BASICS · 10 CARDS", "Your deck is
/// ready", "Use these cards to review the main terms in Week 1.", the
/// check), the deck's first two cards as samples ("Sample card · CPU" over
/// its answer), and "Back to My Materials" (→ 92, where the deck now is).
/// Back returns to "Create flashcards", as the prototype does.
///
/// The deck loads under a loader; a failed load retries.
class FlashcardsReadyScreen extends ConsumerWidget {
  const FlashcardsReadyScreen({super.key, required this.deckId});

  final String deckId;

  static const title = 'Flashcards ready';
  static const heading = 'Your deck is ready';
  static const backLabel = 'Back to My Materials';

  /// How many cards the page shows as samples.
  static const sampleCount = 2;

  /// "COMPUTER BASICS · 10 CARDS".
  static String eyebrowOf(FlashcardDeck deck) =>
      '${deck.topic.toUpperCase()} · ${deck.cards.length} '
      '${deck.cards.length == 1 ? 'CARD' : 'CARDS'}';

  /// "Use these cards to review the main terms in Week 1."
  static String bodyOf(StudyMaterial material) => switch (material.week) {
    final week? => 'Use these cards to review the main terms in Week $week.',
    null => 'Use these cards to review the main terms.',
  };

  /// "Sample card · CPU".
  static String sampleTitleOf(Flashcard card) =>
      'Sample card · ${card.question}';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.createFlashcards);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(flashcardsReadyProvider(deckId));
    final Widget card;
    final List<Widget> children;
    if (view.value case (:final deck, :final material)) {
      card = AppStatusCard(
        eyebrow: eyebrowOf(deck),
        title: heading,
        body: bodyOf(material),
        icon: AppIcons.circleCheck,
        tone: AppStatusTone.sprout,
      );
      children = [
        for (final sample in deck.cards.take(sampleCount))
          AppInfoRow(title: sampleTitleOf(sample), caption: sample.answer),
      ];
    } else if (view.hasError && !view.isLoading) {
      card = ErrorState(
        onRetry: () => ref.invalidate(flashcardsReadyProvider(deckId)),
      );
      children = const [];
    } else {
      card = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
      children = const [];
    }
    return StatusScaffold(
      title: title,
      onBack: () => _back(context),
      card: card,
      primaryLabel: backLabel,
      onPrimary: () => context.go(Routes.study),
      children: children,
    );
  }
}
