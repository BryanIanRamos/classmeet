import 'dart:math';

import '../../../data/models/create.dart';

/// A spell the player casts with charge in a Boss Fight (D-32). Charge
/// comes from right answers; no spell answers a question for the player.
enum PlayerSpell {
  shield('Shield', 2, 'Your next wrong answer costs no heart.'),
  hint('Hint', 2, 'Makes this question one step easier.'),
  heal('Heal', 3, 'Get back one heart.'),
  powerStrike('Power strike', 3, 'Your next right answer hits twice.'),
  anchor('Anchor', 2, 'The boss keeps the question type after your next hit.');

  const PlayerSpell(this.label, this.cost, this.description);

  final String label;

  /// Charge it takes to cast.
  final int cost;
  final String description;

  /// The spells every run starts with; the others are learned at camp.
  static const starting = [shield, hint];
}

/// A spell an enemy casts in a Boss Fight (D-32). It shows it one question
/// ahead ([warning]), then it acts on that question ([active]).
enum EnemySpell {
  armor(
    'Armor',
    'Your next right answer only breaks its armor.',
    'Armor is up: a right answer only breaks it.',
  ),
  regenerate(
    'Regenerate',
    'If you miss the next question, it heals 1 heart.',
    'If you miss this question, it heals 1 heart.',
  ),
  silence(
    'Silence',
    "You can't cast spells on the next question.",
    "Silenced: you can't cast spells on this question.",
  ),
  hourglass(
    'Hourglass',
    'The next question has a timer.',
    'Answer before the time runs out.',
  ),
  blind(
    'Blind',
    'The next question has no choices or letters: type the answer.',
    'Blinded: no choices or letters, type the answer.',
  );

  const EnemySpell(this.label, this.warning, this.active);

  final String label;

  /// What it will do on the next question, shown while the player answers
  /// the one before.
  final String warning;

  /// What it does on the question on screen.
  final String active;
}

/// The enemies of a Boss Fight adventure, met in this order (D-32). Each
/// asks in one question type, from easy to hard, and the boss mixes them.
/// The names and the placeholder looks are ClassMeet's own.
enum BossFightEnemy {
  fibSprite(
    'Fib Sprite',
    QuestionType.trueOrFalse,
    [EnemySpell.armor],
    cadence: 3,
    weight: 2,
  ),
  muddleImp(
    'Muddle Imp',
    QuestionType.multipleChoice,
    [EnemySpell.regenerate],
    cadence: 3,
    weight: 3,
  ),
  blankGolem(
    'Blank Golem',
    QuestionType.fillInTheBlanks,
    [EnemySpell.silence],
    cadence: 3,
    weight: 3,
  ),

  /// The boss: starts in identification (or the hardest type the quiz
  /// allows) and switches the type after every hit (D-31).
  examWarden(
    'Exam Warden',
    QuestionType.identification,
    [EnemySpell.blind, EnemySpell.hourglass, EnemySpell.armor],
    cadence: 2,
    weight: 5,
  );

  const BossFightEnemy(
    this.label,
    this.mode,
    this.spells, {
    required this.cadence,
    required this.weight,
  });

  final String label;

  /// The question type it asks in.
  final QuestionType mode;

  /// The spells it casts, in turn.
  final List<EnemySpell> spells;

  /// It casts on every [cadence]th question of its fight.
  final int cadence;

  /// Its share of the adventure's hearts.
  final int weight;

  bool get isBoss => this == examWarden;

  /// The fewest hearts it gets, however short the quiz.
  int get minHearts => isBoss ? 2 : 1;

  /// The enemies before the boss, in order.
  static const path = [fibSprite, muddleImp, blankGolem];

  /// The spell it casts on question [index] (counted from 0) of its fight,
  /// or null when it casts nothing there.
  EnemySpell? spellAt(int index) {
    if ((index + 1) % cadence != 0) return null;
    final cast = (index + 1) ~/ cadence - 1;
    return spells[cast % spells.length];
  }
}

/// One fight of an adventure: who, in which type, with how many hearts.
final class BossFightStage {
  const BossFightStage({
    required this.enemy,
    required this.mode,
    required this.hearts,
  });

  final BossFightEnemy enemy;

  /// The question type the enemy asks in; the boss starts in it.
  final QuestionType mode;
  final int hearts;

  bool get isBoss => enemy.isBoss;
}

/// How hard a Boss Fight is (D-37): the enemies' hearts in all for each
/// question of the quiz, and the most they can have. Normal is D-32's (as
/// many hearts as questions, at most 30); Hard brings questions round again,
/// Easy ends sooner. The player's hearts stay the same.
enum BossFightLevel {
  easy('Easy', 0.6, 18),
  normal('Normal', 1, 30),
  hard('Hard', 1.5, 45);

  const BossFightLevel(this.label, this.heartsPerQuestion, this.maxTotalHearts);

  final String label;
  final double heartsPerQuestion;
  final int maxTotalHearts;

  /// The enemies' hearts in all for [questionCount] questions, before each
  /// enemy's minimum and [maxTotalHearts].
  int heartsFor(int questionCount) =>
      (questionCount * heartsPerQuestion).round();
}

/// Lays out an adventure for a quiz (D-32).
abstract final class BossFightPlan {
  /// All the enemies' hearts together match the quiz's questions, within
  /// these bounds, at [BossFightLevel.normal].
  static const maxTotalHearts = 30;

  /// A quiz with fewer questions meets at most two enemies before the boss:
  /// Fib Sprite stays home.
  static const fullPathQuestions = 8;

  /// The boss's first type: the hardest the quiz allows.
  static const bossModes = [
    QuestionType.identification,
    QuestionType.fillInTheBlanks,
    QuestionType.multipleChoice,
    QuestionType.trueOrFalse,
  ];

  /// The fights for a quiz of [questionCount] questions that can be asked
  /// in [modes]: each enemy whose type the quiz allows, then the boss, with
  /// hearts for the [level]. Empty when the quiz has nothing to ask.
  static List<BossFightStage> of({
    required int questionCount,
    required Set<QuestionType> modes,
    BossFightLevel level = BossFightLevel.normal,
  }) {
    if (questionCount <= 0 || modes.isEmpty) return const [];
    final enemies = [
      for (final e in BossFightEnemy.path)
        if (modes.contains(e.mode)) e,
    ];
    if (questionCount < fullPathQuestions && enemies.length > 2) {
      enemies.remove(BossFightEnemy.fibSprite);
    }
    final foes = [...enemies, BossFightEnemy.examWarden];
    final hearts = heartsOf(questionCount, foes, level: level);
    final bossMode = bossModes.firstWhere(modes.contains);
    return [
      for (var i = 0; i < foes.length; i++)
        BossFightStage(
          enemy: foes[i],
          mode: foes[i].isBoss ? bossMode : foes[i].mode,
          hearts: hearts[i],
        ),
    ];
  }

  /// [foes]' hearts for a quiz of [questionCount] questions: together as
  /// many as the [level] gives for them (within each one's minimum and the
  /// level's most), shared by weight. Rounding gives the leftover hearts to
  /// the largest remainders, and a tie to the later fight.
  static List<int> heartsOf(
    int questionCount,
    List<BossFightEnemy> foes, {
    BossFightLevel level = BossFightLevel.normal,
  }) {
    if (foes.isEmpty) return const [];
    final least = foes.fold<int>(0, (sum, f) => sum + f.minHearts);
    final total = min(
      max(level.heartsFor(questionCount), least),
      max(least, level.maxTotalHearts),
    );
    final weights = foes.fold<int>(0, (sum, f) => sum + f.weight);
    final exact = [for (final f in foes) total * f.weight / weights];
    final hearts = [
      for (var i = 0; i < foes.length; i++)
        max(foes[i].minHearts, exact[i].floor()),
    ];
    // Short of the total: the largest remainders first, later on a tie.
    // Over it (minimums pushed it up): the smallest remainders give back.
    var left = total - hearts.fold<int>(0, (sum, h) => sum + h);
    while (left != 0) {
      var pick = -1;
      for (var i = 0; i < foes.length; i++) {
        if (left < 0 && hearts[i] <= foes[i].minHearts) continue;
        if (pick < 0) {
          pick = i;
          continue;
        }
        final rest = exact[i] - hearts[i];
        final best = exact[pick] - hearts[pick];
        if (left > 0 ? rest >= best : rest < best) pick = i;
      }
      final step = left > 0 ? 1 : -1;
      hearts[pick] += step;
      left -= step;
    }
    return hearts;
  }
}
