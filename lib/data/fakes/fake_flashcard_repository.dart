import '../models/flashcard.dart';
import '../repositories/flashcard_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/flashcard_samples.dart';

/// In-memory [FlashcardRepository] over [sampleDecks] (and [sharedDecks],
/// by id only); decks made with
/// "Create flashcards" (CP4) join it ([addDeck]).
final class FakeFlashcardRepository implements FlashcardRepository {
  FakeFlashcardRepository(this._config);

  final FakeConfig _config;
  final List<FlashcardDeck> _decks = [...sampleDecks];

  /// Adds a new deck, first: it is the one studied last. Fake-only.
  void addDeck(FlashcardDeck deck) => _decks.insert(0, deck);

  @override
  Future<List<FlashcardDeck>> fetchDecks() =>
      _config.answerList('fetchDecks', () => List.of(_decks));

  @override
  Future<FlashcardDeck> fetchDeck(String deckId) =>
      _config.answer('fetchDeck', () {
        // Friends' decks open by id but stay out of the list (D-43).
        for (final deck in [..._decks, ...sharedDecks]) {
          if (deck.id == deckId) return deck;
        }
        throw RepositoryException('Unknown deck "$deckId"');
      });
}
