import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_flashcard_repository.dart';
import 'package:classmeet/data/fakes/samples/material_samples.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  late FakeFlashcardRepository repo;
  setUp(() => repo = FakeFlashcardRepository(FakeConfig.instant));

  test("a friend's shared deck opens by id but isn't listed (D-43)", () async {
    final deck = await repo.fetchDeck('os-terms-flashcards');
    expect(deck.title, 'Operating System Terms');
    expect(deck.cards, hasLength(6));
    expect(
      (await repo.fetchDecks()).map((d) => d.id),
      isNot(contains('os-terms-flashcards')),
    );
  });

  group('sample', () {
    test('the tool opens Networking first, as CS6 shows', () async {
      final decks = await repo.fetchDecks();
      expect(decks.map((d) => d.id), [
        'networking-flashcards',
        'hardware-flashcards',
      ]);
    });

    test('CS6/CS7: the DNS card heads the 24-card Networking deck', () async {
      final deck = await repo.fetchDeck('networking-flashcards');
      expect(deck.title, 'Networking Flashcards');
      expect(deck.topic, 'Networking basics');
      expect(deck.cards, hasLength(24));
      final dns = deck.cards.first;
      expect(dns.question, 'What does DNS stand for?');
      expect(dns.hint, 'Think of the full name before you flip.');
      expect(dns.answer, 'Domain Name System');
      expect(
        dns.explanation,
        'DNS translates human-readable domain names into IP addresses.',
      );
      expect(
        dns.example,
        'DNS helps your device find the server for a website.',
      );
    });

    test('each flashcards material has a deck of its card count', () async {
      final materials = sampleMaterials(
        DateTime(2026, 12, 8),
      ).where((m) => m.kind == MaterialKind.flashcards);
      expect(materials, isNotEmpty);
      for (final material in materials) {
        final deck = await repo.fetchDeck(material.id);
        expect(deck.title, material.title, reason: material.id);
        expect(
          deck.cards,
          hasLength(material.pagesOrSlides),
          reason: material.id,
        );
      }
    });

    test('card ids are unique within a deck', () async {
      for (final deck in await repo.fetchDecks()) {
        final ids = deck.cards.map((c) => c.id);
        expect(ids.toSet(), hasLength(ids.length), reason: deck.id);
      }
    });

    test('an unknown deck throws', () {
      expect(repo.fetchDeck('nope'), throwsA(isA<RepositoryException>()));
    });
  });

  test('empty scenario: no decks', () async {
    expect(await FakeFlashcardRepository(_empty).fetchDecks(), isEmpty);
  });

  test('error scenario: every call throws', () {
    final failing = FakeFlashcardRepository(_error);
    expect(failing.fetchDecks(), throwsA(isA<RepositoryException>()));
    expect(
      failing.fetchDeck('networking-flashcards'),
      throwsA(isA<RepositoryException>()),
    );
  });
}
