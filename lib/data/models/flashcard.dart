/// One flashcard (CS6, CS7): the [question] side with a [hint], and the
/// [answer] side with its [explanation] and an [example] ("Quick example").
final class Flashcard {
  const Flashcard({
    required this.id,
    required this.question,
    required this.answer,
    this.hint,
    this.explanation,
    this.example,
  });

  final String id;

  /// "What does DNS stand for?"
  final String question;

  /// "Think of the full name before you flip."
  final String? hint;

  /// "Domain Name System"
  final String answer;

  /// "DNS translates human-readable domain names into IP addresses."
  final String? explanation;

  /// "DNS helps your device find the server for a website."
  final String? example;

  Flashcard copyWith({
    String? id,
    String? question,
    String? answer,
    String? hint,
    String? explanation,
    String? example,
  }) => Flashcard(
    id: id ?? this.id,
    question: question ?? this.question,
    answer: answer ?? this.answer,
    hint: hint ?? this.hint,
    explanation: explanation ?? this.explanation,
    example: example ?? this.example,
  );
}

/// A deck of [cards] (CS6): "Networking Flashcards", on "Networking basics".
/// Its id is the study material's (`MaterialKind.flashcards`).
final class FlashcardDeck {
  const FlashcardDeck({
    required this.id,
    required this.title,
    required this.topic,
    required this.cards,
  });

  final String id;
  final String title;
  final String topic;
  final List<Flashcard> cards;

  FlashcardDeck copyWith({
    String? id,
    String? title,
    String? topic,
    List<Flashcard>? cards,
  }) => FlashcardDeck(
    id: id ?? this.id,
    title: title ?? this.title,
    topic: topic ?? this.topic,
    cards: cards ?? this.cards,
  );
}
