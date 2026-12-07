import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/flashcard.dart';
import '../../../data/providers.dart';

/// The deck the Flashcards screen studies (CS6): the deck [deckId] names, or
/// with null the first of the decks (the Flashcards tool on 92 opens the deck
/// studied last). Null when there is no deck to study: none at all, or one
/// without cards. Read again each time the screen opens.
final flashcardDeckProvider = FutureProvider.autoDispose
    .family<FlashcardDeck?, String?>((ref, deckId) async {
      final repository = ref.watch(flashcardRepositoryProvider);
      final deck = deckId == null
          ? (await repository.fetchDecks()).firstOrNull
          : await repository.fetchDeck(deckId);
      return deck == null || deck.cards.isEmpty ? null : deck;
    });
