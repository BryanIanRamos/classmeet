import 'package:classmeet/data/models/flashcard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const card = Flashcard(
    id: 'dns',
    question: 'What does DNS stand for?',
    hint: 'Think of the full name before you flip.',
    answer: 'Domain Name System',
    explanation: 'DNS translates names into IP addresses.',
    example: 'DNS finds the server for a website.',
  );
  const deck = FlashcardDeck(
    id: 'networking-flashcards',
    title: 'Networking Flashcards',
    topic: 'Networking basics',
    cards: [card],
  );

  test('Flashcard.copyWith keeps all fields', () {
    final c = card.copyWith();
    expect(c.id, card.id);
    expect(c.question, card.question);
    expect(c.hint, card.hint);
    expect(c.answer, card.answer);
    expect(c.explanation, card.explanation);
    expect(c.example, card.example);
  });

  test('Flashcard.copyWith replaces fields', () {
    final c = card.copyWith(answer: 'Domain names', example: 'example.com');
    expect(c.answer, 'Domain names');
    expect(c.example, 'example.com');
    expect(c.question, card.question);
  });

  test('a card needs no hint, explanation or example', () {
    const bare = Flashcard(id: 'x', question: 'Q', answer: 'A');
    expect(bare.hint, isNull);
    expect(bare.explanation, isNull);
    expect(bare.example, isNull);
  });

  test('FlashcardDeck.copyWith keeps and replaces fields', () {
    final same = deck.copyWith();
    expect(same.id, deck.id);
    expect(same.title, deck.title);
    expect(same.topic, deck.topic);
    expect(same.cards, deck.cards);
    expect(deck.copyWith(title: 'Hardware').title, 'Hardware');
  });
}
