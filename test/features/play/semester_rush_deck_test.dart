import 'dart:math';

import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/application/semester_rush_board.dart';
import 'package:classmeet/features/play/application/semester_rush_deck.dart';
import 'package:classmeet/features/play/application/semester_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The questions of a Semester Rush match (D-34): asked by difficulty,
/// each once before any comes again, from the zone's category first.

Question _q(int i, {String? category, String answer = 'Byte'}) => Question(
  id: 'q$i',
  prompt: 'Question $i?',
  category: category,
  options: [answer, 'Bit $i', 'Word $i', 'Nibble $i'],
  correctIndex: 0,
);

List<Question> _questions(int n, {String? category}) => [
  for (var i = 0; i < n; i++) _q(i, category: category),
];

void main() {
  test('needs at least 12 questions to be played', () {
    expect(RushDeck(_questions(11), Random(1)).isPlayable, isFalse);
    expect(RushDeck(_questions(12), Random(1)).isPlayable, isTrue);
  });

  test('a question that cannot be asked is left out', () {
    final deck = RushDeck([
      ..._questions(3),
      const Question(id: 'empty', prompt: 'No options?', correctIndex: 0),
    ], Random(1));
    expect(deck.length, 3);
  });

  test('each difficulty asks in its own way', () {
    final deck = RushDeck(_questions(12), Random(1));
    expect(deck.difficulties, RushDifficulty.values.toSet());
    expect(deck.draw(RushDifficulty.easy)!.mode, QuestionType.trueOrFalse);
    expect(deck.draw(RushDifficulty.medium)!.mode, QuestionType.multipleChoice);
    expect(deck.draw(RushDifficulty.hard)!.mode, QuestionType.identification);
  });

  test('every question once before any comes again', () {
    final deck = RushDeck(_questions(12), Random(3));
    final first = [
      for (var i = 0; i < 12; i++)
        deck.draw(RushDifficulty.medium)!.question.id,
    ];
    expect(first.toSet(), hasLength(12));
    final again = [
      for (var i = 0; i < 12; i++)
        deck.draw(RushDifficulty.medium)!.question.id,
    ];
    expect(again, first);
  });

  test('a long answer is never typed: no Hard without short answers', () {
    final deck = RushDeck([
      for (var i = 0; i < 12; i++)
        _q(i, answer: 'A very long answer that nobody would type out $i'),
    ], Random(1));
    expect(deck.difficulties, {RushDifficulty.easy, RushDifficulty.medium});
    expect(deck.draw(RushDifficulty.hard), isNull);
  });

  test('a zone asks from its category first, then the whole quiz', () {
    final deck = RushDeck([
      ..._questions(6, category: 'Bits'),
      for (var i = 6; i < 12; i++) _q(i, category: 'Bytes'),
    ], Random(1));
    final board = RushBoard(categories: deck.categories);
    expect(
      [for (final z in board.zones) z.category],
      ['Bits', 'Bytes', 'Bits', 'Bytes'],
    );
    final bytes = board.zones[1];
    final asked = [
      for (var i = 0; i < 6; i++)
        deck.draw(RushDifficulty.medium, zone: bytes)!.question.category,
    ];
    expect(asked, everyElement('Bytes'));
    expect(
      deck.draw(
        RushDifficulty.medium,
        zone: const RushZone(name: 'Gone', category: 'Gone'),
      ),
      isNotNull,
    );
  });

  test('the categories feed the board', () {
    final deck = RushDeck(_questions(12, category: 'Intro'), Random(1));
    expect(deck.categories.toSet(), {'Intro'});
    expect(RushBoard(categories: deck.categories).zones.first.name, 'Library');
  });
}
