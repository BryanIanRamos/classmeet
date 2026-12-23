import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/flashcard.dart';
import '../../../data/models/material.dart';
import '../../../data/models/reader.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../study/application/study_materials_providers.dart';
import 'quiz_draft_controller.dart';

/// What an AI tool's setup page shows (v2 CP4, CP6, CP8, CP9): the reviewer
/// it works from (the first quiz source, "ITE13 · Week 1: Computer Basics";
/// null without reviewers) and the user's Talons.
typedef AiToolSetupView = ({QuizSource? source, int talons});

/// The setup page's source and balance, loaded together. Read again each
/// time a page opens.
final aiToolSetupProvider = FutureProvider.autoDispose<AiToolSetupView>((
  ref,
) async {
  final (sources, wallet) = await (
    ref.watch(quizSourcesProvider.future),
    ref.watch(walletProvider.future),
  ).wait;
  return (source: sources.firstOrNull, talons: wallet.talons);
});

/// Where an AI tool's run stands: making it, or failed (the page says so and
/// the button works again).
final class AiToolRunState {
  const AiToolRunState({this.running = false, this.failed = false});

  final bool running;
  final bool failed;
}

/// Runs one AI tool from its setup page. [generate] makes the tool's result
/// from a reviewer and returns its id (a new deck's id for Flashcards, the
/// reviewer's own for an aid the reader serves: the visual summary, the
/// worked example, the summary), or
/// null when a run is going or it failed ([AiToolRunState.failed]: no
/// Talon spent, or not enough). Afterwards the balance and the Study lists
/// reload, so the new deck shows in My Materials (92). The provider stays
/// alive until the run is done.
class AiToolController extends Notifier<AiToolRunState> {
  AiToolController(this.tool);

  final CreateTool tool;

  @override
  AiToolRunState build() => const AiToolRunState();

  Future<String?> generate(String sourceMaterialId) async {
    if (state.running) return null;
    final keepAlive = ref.keepAlive();
    state = const AiToolRunState(running: true);
    try {
      final id = await _run(sourceMaterialId);
      if (!ref.mounted) return null;
      ref.invalidate(walletProvider);
      invalidateStudyMaterials(ref.invalidate);
      state = const AiToolRunState();
      return id;
    } on Object {
      if (ref.mounted) state = const AiToolRunState(failed: true);
      return null;
    } finally {
      keepAlive.close();
    }
  }

  /// Back from "Generation interrupted" (CP10) to the setup page.
  void dismissFailure() {
    if (state.failed) state = const AiToolRunState();
  }

  Future<String> _run(String sourceMaterialId) async {
    final create = ref.read(createRepositoryProvider);
    return switch (tool) {
      CreateTool.flashcards => (await create.generateFlashcards(
        sourceMaterialId: sourceMaterialId,
      )).id,
      CreateTool.visualSummaries ||
      CreateTool.stepByStep ||
      CreateTool.readingSummaries => await _aid(sourceMaterialId),
      _ => throw UnsupportedError('${tool.name} has no AI run yet'),
    };
  }

  /// An aid's run; the reader then serves it for [sourceMaterialId].
  Future<String> _aid(String sourceMaterialId) async {
    await ref
        .read(createRepositoryProvider)
        .generateStudyAid(tool, sourceMaterialId: sourceMaterialId);
    return sourceMaterialId;
  }
}

final aiToolControllerProvider = NotifierProvider.autoDispose
    .family<AiToolController, AiToolRunState, CreateTool>(AiToolController.new);

/// What "Flashcards ready" (CP5) shows: the new deck and its material (its
/// week heads the page).
typedef FlashcardsReadyView = ({FlashcardDeck deck, StudyMaterial material});

/// The ready page of one new deck, loaded together.
final flashcardsReadyProvider = FutureProvider.autoDispose
    .family<FlashcardsReadyView, String>((ref, deckId) async {
      final (deck, material) = await (
        ref.watch(flashcardRepositoryProvider).fetchDeck(deckId),
        ref.watch(materialRepositoryProvider).fetchMaterial(deckId),
      ).wait;
      return (deck: deck, material: material);
    });

/// What "Visual summary ready" (CP7) shows: the reviewer (its title heads
/// the card) and its visual summary.
typedef VisualSummaryView = ({StudyMaterial material, VisualSummary summary});

/// The visual summary page of one reviewer, loaded together.
final visualSummaryReadyProvider = FutureProvider.autoDispose
    .family<VisualSummaryView, String>((ref, materialId) async {
      final (material, summary) = await (
        ref.watch(materialRepositoryProvider).fetchMaterial(materialId),
        ref.watch(readerRepositoryProvider).fetchVisualSummary(materialId),
      ).wait;
      return (material: material, summary: summary);
    });
