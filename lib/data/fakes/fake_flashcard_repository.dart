import '../models/flashcard.dart';
import '../repositories/flashcard_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/flashcard_samples.dart';

/// In-memory [FlashcardRepository] over [sampleDecks].
final class FakeFlashcardRepository implements FlashcardRepository {
  FakeFlashcardRepository(this._config);

  final FakeConfig _config;

  @override
  Future<List<FlashcardDeck>> fetchDecks() =>
      _config.answerList('fetchDecks', () => List.of(sampleDecks));

  @override
  Future<FlashcardDeck> fetchDeck(String deckId) =>
      _config.answer('fetchDeck', () {
        for (final deck in sampleDecks) {
          if (deck.id == deckId) return deck;
        }
        throw RepositoryException('Unknown deck "$deckId"');
      });
}
