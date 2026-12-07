import '../models/create.dart';
import '../models/flashcard.dart';
import '../models/quiz.dart';

/// Creating study tools (119–121) and the quiz wizard's generation (114–118).
abstract interface class CreateRepository {
  /// "Continue creating" drafts (121).
  Future<List<Draft>> fetchDrafts();

  /// Generates a quiz from [setup], emitting each stage (117) until
  /// [GenerationStage.done] (with the new quiz id) or
  /// [GenerationStage.failed]. Spends the tool's talon cost first.
  Stream<GenerationJob> generateQuiz(QuizSetup setup);

  /// Saves the manual quiz [draft] (CP1–CP3) to the user's quizzes, newest
  /// first, and returns it. Free: no Talons are spent.
  Future<Quiz> saveManualQuiz(ManualQuizDraft draft);

  /// Makes a flashcard deck from the reviewer [sourceMaterialId] ("Create
  /// flashcards", CP4) and returns it; it joins the decks and the user's
  /// materials under its id. Spends the tool's Talon cost first.
  Future<FlashcardDeck> generateFlashcards({required String sourceMaterialId});
}
