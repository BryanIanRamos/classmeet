import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/features/play/application/boss_fight_adventure.dart';
import 'package:flutter_test/flutter_test.dart';

/// How a Boss Fight adventure is laid out for a quiz (D-32): which enemies
/// come, in which question type, with how many hearts.

const _all = {
  QuestionType.multipleChoice,
  QuestionType.trueOrFalse,
  QuestionType.identification,
  QuestionType.fillInTheBlanks,
};

List<int> _hearts(int questions, {Set<QuestionType> modes = _all}) => [
  for (final s in BossFightPlan.of(questionCount: questions, modes: modes))
    s.hearts,
];

List<BossFightEnemy> _foes(int questions, {Set<QuestionType> modes = _all}) => [
  for (final s in BossFightPlan.of(questionCount: questions, modes: modes))
    s.enemy,
];

void main() {
  group('stages', () {
    test('three enemies from easy to hard, then the boss', () {
      final stages = BossFightPlan.of(questionCount: 20, modes: _all);
      expect(
        [for (final s in stages) s.enemy],
        [
          BossFightEnemy.fibSprite,
          BossFightEnemy.muddleImp,
          BossFightEnemy.blankGolem,
          BossFightEnemy.examWarden,
        ],
      );
      expect(
        [for (final s in stages) s.mode],
        [
          QuestionType.trueOrFalse,
          QuestionType.multipleChoice,
          QuestionType.fillInTheBlanks,
          QuestionType.identification,
        ],
      );
      expect(stages.last.isBoss, isTrue);
      expect(stages.where((s) => s.isBoss), hasLength(1));
    });

    test('a quiz under 8 questions leaves Fib Sprite out', () {
      expect(_foes(7), [
        BossFightEnemy.muddleImp,
        BossFightEnemy.blankGolem,
        BossFightEnemy.examWarden,
      ]);
      expect(_foes(8), hasLength(4));
    });

    test('a type the quiz cannot ask is skipped', () {
      // Long answers: nothing to type.
      const picked = {QuestionType.multipleChoice, QuestionType.trueOrFalse};
      final stages = BossFightPlan.of(questionCount: 12, modes: picked);
      expect(
        [for (final s in stages) s.enemy],
        [
          BossFightEnemy.fibSprite,
          BossFightEnemy.muddleImp,
          BossFightEnemy.examWarden,
        ],
      );
      // The boss starts in the hardest type left.
      expect(stages.last.mode, QuestionType.multipleChoice);
    });

    test('a short quiz keeps two enemies even when a type is missing', () {
      const picked = {QuestionType.multipleChoice, QuestionType.trueOrFalse};
      expect(_foes(4, modes: picked), [
        BossFightEnemy.fibSprite,
        BossFightEnemy.muddleImp,
        BossFightEnemy.examWarden,
      ]);
    });

    test('a quiz of true or false statements meets Fib Sprite only', () {
      const tf = {QuestionType.trueOrFalse};
      final stages = BossFightPlan.of(questionCount: 10, modes: tf);
      expect(
        [for (final s in stages) s.enemy],
        [BossFightEnemy.fibSprite, BossFightEnemy.examWarden],
      );
      expect(stages.last.mode, QuestionType.trueOrFalse);
    });

    test('nothing to ask, no adventure', () {
      expect(BossFightPlan.of(questionCount: 0, modes: _all), isEmpty);
      expect(BossFightPlan.of(questionCount: 5, modes: const {}), isEmpty);
    });
  });

  group('hearts follow the quiz size', () {
    test('together as many hearts as questions', () {
      expect(_hearts(20), [3, 4, 5, 8]);
      expect(_hearts(13), [2, 3, 3, 5]);
      expect(_hearts(10), [2, 2, 2, 4]);
      expect(_hearts(8), [1, 2, 2, 3]);
      expect(_hearts(7), [2, 2, 3]);
    });

    test('more questions, more hearts, the boss always the most', () {
      var before = 0;
      for (var n = 1; n <= 40; n++) {
        final hearts = _hearts(n);
        final total = hearts.fold(0, (sum, h) => sum + h);
        expect(total, greaterThanOrEqualTo(before), reason: '$n questions');
        before = total;
        final boss = hearts.last;
        for (final h in hearts.take(hearts.length - 1)) {
          expect(h, lessThanOrEqualTo(boss), reason: '$n questions');
          expect(h, greaterThanOrEqualTo(1));
        }
        expect(boss, greaterThanOrEqualTo(2));
      }
    });

    test('a long quiz is capped at 30 hearts', () {
      expect(_hearts(50), [5, 7, 7, 11]);
      expect(_hearts(200).fold(0, (sum, h) => sum + h), 30);
    });

    test('a tiny quiz gets the fewest hearts', () {
      expect(_hearts(1), [1, 1, 2]);
      expect(_hearts(3), [1, 1, 2]);
      expect(_hearts(4), [1, 1, 2]);
      expect(_hearts(5), [1, 2, 2]);
    });

    test('later fights never get fewer hearts than earlier ones', () {
      for (var n = 1; n <= 40; n++) {
        final hearts = _hearts(n);
        for (var i = 1; i < hearts.length; i++) {
          expect(
            hearts[i],
            greaterThanOrEqualTo(hearts[i - 1]),
            reason: '$n questions: $hearts',
          );
        }
      }
    });
  });

  group('levels (D-37)', () {
    int total(int questions, BossFightLevel level) => BossFightPlan.of(
      questionCount: questions,
      modes: _all,
      level: level,
    ).fold(0, (sum, s) => sum + s.hearts);

    test('Normal is the plan as before', () {
      for (final n in [1, 7, 13, 20, 50]) {
        expect(
          total(n, BossFightLevel.normal),
          _hearts(n).fold(0, (sum, h) => sum + h),
          reason: '$n questions',
        );
      }
    });

    test('Hard gives half as many hearts again, Easy about 60%', () {
      expect(total(20, BossFightLevel.easy), 12);
      expect(total(20, BossFightLevel.normal), 20);
      expect(total(20, BossFightLevel.hard), 30);
      expect(total(13, BossFightLevel.easy), 8);
      expect(total(13, BossFightLevel.hard), 20);
    });

    test('each level has its own most', () {
      expect(total(200, BossFightLevel.easy), 18);
      expect(total(200, BossFightLevel.normal), 30);
      expect(total(200, BossFightLevel.hard), 45);
    });

    test('a tiny quiz keeps each enemy\'s minimum at every level', () {
      for (final level in BossFightLevel.values) {
        expect(total(2, level), 4, reason: level.name);
      }
    });

    test('Easy never has more hearts than Normal, Hard never fewer', () {
      for (var n = 1; n <= 60; n++) {
        final easy = total(n, BossFightLevel.easy);
        final normal = total(n, BossFightLevel.normal);
        final hard = total(n, BossFightLevel.hard);
        expect(easy, lessThanOrEqualTo(normal), reason: '$n questions');
        expect(hard, greaterThanOrEqualTo(normal), reason: '$n questions');
      }
    });
  });

  group('enemy spells', () {
    test('an enemy casts on every third question', () {
      const fib = BossFightEnemy.fibSprite;
      expect(
        [for (var i = 0; i < 9; i++) fib.spellAt(i)],
        [
          null,
          null,
          EnemySpell.armor,
          null,
          null,
          EnemySpell.armor,
          null,
          null,
          EnemySpell.armor,
        ],
      );
    });

    test('the boss casts on every second question, its spells in turn', () {
      const boss = BossFightEnemy.examWarden;
      expect(
        [for (var i = 0; i < 8; i++) boss.spellAt(i)],
        [
          null,
          EnemySpell.blind,
          null,
          EnemySpell.hourglass,
          null,
          EnemySpell.armor,
          null,
          EnemySpell.blind,
        ],
      );
    });

    test('each enemy has its own spell', () {
      expect(BossFightEnemy.muddleImp.spellAt(2), EnemySpell.regenerate);
      expect(BossFightEnemy.blankGolem.spellAt(2), EnemySpell.silence);
    });
  });

  group('player spells', () {
    test('a run starts with Shield and Hint', () {
      expect(PlayerSpell.starting, [PlayerSpell.shield, PlayerSpell.hint]);
    });

    test('costs', () {
      expect(
        {for (final s in PlayerSpell.values) s: s.cost},
        {
          PlayerSpell.shield: 2,
          PlayerSpell.hint: 2,
          PlayerSpell.heal: 3,
          PlayerSpell.powerStrike: 3,
          PlayerSpell.anchor: 2,
        },
      );
    });
  });
}
