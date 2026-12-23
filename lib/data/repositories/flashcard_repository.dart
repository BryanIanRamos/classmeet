import '../models/flashcard.dart';

/// Flashcard decks (CS6, CS7).
abstract interface class FlashcardRepository {
  /// Every deck, the one studied last first; the Flashcards tool (92) opens
  /// the first.
  Future<List<FlashcardDeck>> fetchDecks();

  /// One deck by its material id; throws for an unknown one.
  Future<FlashcardDeck> fetchDeck(String deckId);
}
