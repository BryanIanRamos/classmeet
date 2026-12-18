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

  /// Drops the generated quiz [quizId] from the user's quizzes: "Regenerate"
  /// on "Review questions" (PP5) makes another in its place. The Talons it
  /// cost are not returned.
  Future<void> discardQuiz(String quizId);

  /// Saves the manual quiz [draft] (CP1–CP3, D-41) to the user's quizzes,
  /// newest first, and returns it. Free: no Talons are spent.
  Future<Quiz> saveManualQuiz(ManualQuizDraft draft);

  /// Replaces the title and questions of the user's manual quiz [quizId]
  /// with [draft] ("Edit quiz", D-41) and returns it; it keeps its place in
  /// the list. Throws for an unknown quiz or one not written by hand.
  Future<Quiz> updateManualQuiz(String quizId, ManualQuizDraft draft);

  /// Makes a flashcard deck from the reviewer [sourceMaterialId] ("Create
  /// flashcards", CP4) and returns it; it joins the decks and the user's
  /// materials under its id. Spends the tool's Talon cost first.
  Future<FlashcardDeck> generateFlashcards({required String sourceMaterialId});

  /// Makes a study aid of [tool] from the reviewer [sourceMaterialId]: the
  /// visual summary (CP6 → CP7), the step-by-step explanation (CP8 → CS11)
  /// or the reading summary (CP9 → CS10), which the reader then serves.
  /// Spends the tool's Talon cost first, if any.
  Future<void> generateStudyAid(
    CreateTool tool, {
    required String sourceMaterialId,
  });
}
