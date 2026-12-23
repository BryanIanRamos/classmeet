import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:classmeet/features/play/application/quiz_formats.dart';
import 'package:flutter_test/flutter_test.dart';

/// Standard by question type (D-37): which questions each type asks and how
/// they are turned.

const _mc = Question(
  id: 'mc',
  prompt: 'Which device is used to enter text into a computer?',
  options: ['Monitor', 'Printer', 'Keyboard', 'Speaker'],
  correctIndex: 2,
);

const _long = Question(
  id: 'long',
  prompt: 'What does an operating system do?',
  options: [
    'It manages the hardware and runs the programs on top of it',
    'It prints',
  ],
  correctIndex: 0,
);

const _tf = Question(
  id: 'tf',
  prompt: 'RAM keeps its contents when the computer is turned off.',
  type: QuestionType.trueOrFalse,
  options: ['True', 'False'],
  correctIndex: 1,
);

const _typed = Question(
  id: 'typed',
  prompt: 'The brain of the computer.',
  type: QuestionType.identification,
  options: ['CPU'],
  correctIndex: 0,
);

const _quiz = [_mc, _long, _tf, _typed];

void main() {
  group('countOf', () {
    test('true or false asks every question that has an answer', () {
      expect(QuizFormats.countOf(_quiz, QuizFormat.trueOrFalse), 4);
    });

    test('multiple choice leaves out a true or false statement', () {
      expect(QuizFormats.countOf(_quiz, QuizFormat.multipleChoice), 3);
    });

    test('identification leaves out long answers and statements', () {
      expect(QuizFormats.countOf(_quiz, QuizFormat.identification), 2);
    });

    test('all asks every question', () {
      expect(QuizFormats.countOf(_quiz, QuizFormat.all), 4);
    });

    test('the sample quiz can be played in every type', () {
      for (final format in QuizFormat.values) {
        expect(
          QuizFormats.countOf(sampleIntroComputingQuestions, format),
          greaterThan(0),
          reason: format.name,
        );
      }
    });
  });

  group('turn', () {
    test('true or false keeps a statement and asks about an answer', () {
      final turned = QuizFormats.turn(_quiz, QuizFormat.trueOrFalse, 7);
      expect(turned.map((q) => q.id), ['mc', 'long', 'tf', 'typed']);
      for (final q in turned) {
        expect(q.type, QuestionType.trueOrFalse);
        expect(q.options, hasLength(2));
      }
      final statement = turned.firstWhere((q) => q.id == 'tf');
      expect(statement.claim, isNull);
      expect(statement.correctIndex, 1);
      final mc = turned.firstWhere((q) => q.id == 'mc');
      expect(mc.claim, isNotNull);
      expect(mc.options, [
        BossFightRounds.trueLabel,
        BossFightRounds.falseLabel,
      ]);
      final honest = mc.claim == 'Keyboard';
      expect(mc.correctIndex, honest ? 0 : 1);
    });

    test('multiple choice keeps own options and borrows for a typed one', () {
      final turned = QuizFormats.turn(_quiz, QuizFormat.multipleChoice, 7);
      expect(turned.map((q) => q.id), ['mc', 'long', 'typed']);
      expect(turned.first.options, _mc.options);
      expect(turned.first.correctIndex, 2);
      final typed = turned.last;
      expect(typed.type, QuestionType.multipleChoice);
      expect(typed.options, contains('CPU'));
      expect(typed.options.length, greaterThan(1));
      expect(typed.options[typed.correctIndex], 'CPU');
    });

    test('identification has the answer as its only option', () {
      final turned = QuizFormats.turn(_quiz, QuizFormat.identification, 7);
      expect(turned.map((q) => q.id), ['mc', 'typed']);
      expect(turned.first.type, QuestionType.identification);
      expect(turned.first.options, ['Keyboard']);
      expect(turned.first.correctIndex, 0);
      expect(turned.first.pattern, isNull);
    });

    test('a turned question keeps what it explains', () {
      final q = QuizFormats.turn(
        sampleIntroComputingQuestions,
        QuizFormat.trueOrFalse,
        1,
      ).first;
      final written = sampleIntroComputingQuestions.first;
      expect(q.id, written.id);
      expect(q.prompt, written.prompt);
      expect(q.category, written.category);
      expect(q.explanation, written.explanation);
      expect(q.sourceLabel, written.sourceLabel);
    });

    test('all shuffles and mixes the types, the same for the same seed', () {
      final a = QuizFormats.turn(
        sampleIntroComputingQuestions,
        QuizFormat.all,
        42,
      );
      final b = QuizFormats.turn(
        sampleIntroComputingQuestions,
        QuizFormat.all,
        42,
      );
      expect(a, hasLength(sampleIntroComputingQuestions.length));
      expect(
        a.map((q) => '${q.id}/${q.type.name}/${q.claim}/${q.options}'),
        b.map((q) => '${q.id}/${q.type.name}/${q.claim}/${q.options}'),
      );
      expect(
        a.map((q) => q.id),
        isNot(sampleIntroComputingQuestions.map((q) => q.id)),
        reason: 'shuffled',
      );
      expect(a.map((q) => q.type).toSet().length, greaterThan(2));
      final fillIn = a.where((q) => q.type == QuestionType.fillInTheBlanks);
      for (final q in fillIn) {
        expect(q.pattern, isNotNull);
        expect(q.options, hasLength(1));
      }
    });

    test('the other types keep the quiz order', () {
      final turned = QuizFormats.turn(
        sampleIntroComputingQuestions,
        QuizFormat.multipleChoice,
        42,
      );
      final order = [
        for (final q in sampleIntroComputingQuestions)
          if (turned.any((t) => t.id == q.id)) q.id,
      ];
      expect(turned.map((q) => q.id), order);
    });
  });

  test('a seed stays the same for an id', () {
    expect(QuizFormats.seedOf('attempt-2'), QuizFormats.seedOf('attempt-2'));
    expect(
      QuizFormats.seedOf('attempt-2'),
      isNot(QuizFormats.seedOf('attempt-3')),
    );
    expect(QuizFormats.seedOf(''), 0x811c9dc5);
  });
}
