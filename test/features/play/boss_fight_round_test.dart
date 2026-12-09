import 'dart:math';

import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/application/boss_fight_round.dart';
import 'package:flutter_test/flutter_test.dart';

/// How a Boss Fight asks one question in each mode (D-31).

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

void main() {
  final rounds = BossFightRounds(const [_mc, _long, _tf, _typed]);

  group('modes', () {
    test('a short multiple choice answer can come in every mode', () {
      expect(rounds.modesOf(_mc), QuestionType.values.toSet());
    });

    test('a long answer is never typed', () {
      expect(rounds.modesOf(_long), {
        QuestionType.multipleChoice,
        QuestionType.trueOrFalse,
      });
    });

    test('a true or false statement stays true or false', () {
      expect(rounds.modesOf(_tf), {QuestionType.trueOrFalse});
    });

    test('a typed question borrows wrong choices from the quiz', () {
      expect(rounds.modesOf(_typed), QuestionType.values.toSet());
      expect(rounds.wrongAnswersOf(_typed), isNot(contains('CPU')));
      expect(rounds.wrongAnswersOf(_typed), contains('Keyboard'));
      // True and False are not answers to borrow.
      expect(rounds.pool, isNot(contains('False')));
    });

    test('a lone typed question cannot be picked', () {
      final alone = BossFightRounds(const [_typed]);
      expect(alone.modesOf(_typed), {
        QuestionType.identification,
        QuestionType.fillInTheBlanks,
      });
    });
  });

  group('rounds', () {
    test('multiple choice keeps the question’s own options', () {
      final r = rounds.roundOf(_mc, QuestionType.multipleChoice, Random(1));
      expect(r.options, _mc.options);
      expect(r.correctIndex, 2);
      expect(r.correctText, 'Keyboard');
      expect(r.isTyped, isFalse);
    });

    test('a typed question as multiple choice holds its answer once', () {
      for (var seed = 0; seed < 20; seed++) {
        final r = rounds.roundOf(
          _typed,
          QuestionType.multipleChoice,
          Random(seed),
        );
        expect(r.options.where((o) => o == 'CPU'), hasLength(1));
        expect(r.options[r.correctIndex], 'CPU');
        expect(r.options.length, lessThanOrEqualTo(4));
        expect(r.options.toSet(), hasLength(r.options.length));
      }
    });

    test('true or false asks about the answer or a wrong one', () {
      final claims = <bool>{};
      for (var seed = 0; seed < 20; seed++) {
        final r = rounds.roundOf(_mc, QuestionType.trueOrFalse, Random(seed));
        expect(r.options, ['True', 'False']);
        final honest = r.claim == 'Keyboard';
        expect(r.correctIndex, honest ? 0 : 1);
        expect(_mc.options, contains(r.claim));
        claims.add(honest);
      }
      expect(claims, {true, false}, reason: 'both kinds of claim come up');
    });

    test('a true or false statement keeps its own answer', () {
      final r = rounds.roundOf(_tf, QuestionType.trueOrFalse, Random(1));
      expect(r.claim, isNull);
      expect(r.correctIndex, 1);
      expect(r.correctText, 'False');
    });

    test('identification is typed and forgiving about case and spaces', () {
      final r = rounds.roundOf(_mc, QuestionType.identification, Random(1));
      expect(r.isTyped, isTrue);
      expect(r.accepts('  keyBOARD '), isTrue);
      expect(r.accepts('Monitor'), isFalse);
      expect(r.correctText, 'Keyboard');
    });

    test('fill in the blanks shows the answer with letters hidden', () {
      final r = rounds.roundOf(_mc, QuestionType.fillInTheBlanks, Random(1));
      expect(r.isTyped, isTrue);
      expect(r.pattern, 'K_y_o_r_');
      expect(r.accepts('keyboard'), isTrue);
    });
  });

  group('patterns', () {
    test('every second character of each word is hidden', () {
      expect(
        BossFightRounds.patternOf('Random Access Memory'),
        'R_n_o_ A_c_s_ M_m_r_',
      );
    });

    test('short words are hidden whole, punctuation stays', () {
      expect(BossFightRounds.patternOf('1'), '_');
      expect(BossFightRounds.patternOf('CPU'), 'C_U');
      expect(BossFightRounds.patternOf('Wi-Fi'), 'W_-_i');
      expect(BossFightRounds.patternOf('Binary  code'), 'B_n_r_ c_d_');
    });
  });
}
