import 'dart:math';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import 'boss_fight_adventure.dart';
import 'quiz_run_controller.dart';

/// The rules of a Boss Fight. The mode is ClassMeet's own (D-31, D-32):
/// Figma has no frame for it, so every number here is assumed. The
/// enemies' hearts follow the quiz size ([BossFightPlan]).
abstract final class BossFightRules {
  /// How long a power-up card that pops up by itself stays (the deal
  /// included) before it closes on its own.
  static const cardTime = Duration(seconds: 4);

  /// The player's hearts for the whole adventure, and the most they can be.
  static const playerHearts = 5;

  /// Hearts back on arriving at camp, and for resting there.
  static const campHeal = 1;
  static const restHeal = 1;

  /// Spells offered at camp, at most, and the order they come in: the
  /// first two not learned yet (Anchor last, near the boss).
  static const campOffers = 2;
  static const campOrder = [
    PlayerSpell.heal,
    PlayerSpell.powerStrike,
    PlayerSpell.anchor,
  ];

  /// Charge: the most it holds, and what a right answer gives, tapped or
  /// typed (recalling is harder).
  static const maxCharge = 6;
  static const tapCharge = 1;
  static const typedCharge = 2;

  /// Hits of a Power strike.
  static const powerStrikeHits = 2;

  /// Seconds to answer under the Hourglass.
  static const hourglassSeconds = 20;

  /// Wrong choices on a multiple choice round, at most.
  static const maxWrongOptions = 3;

  /// An answer can be typed (identification, fill in the blanks) when it is
  /// at most this long and has at most [maxTypedWords] words.
  static const maxTypedLength = 40;
  static const maxTypedWords = 4;

  /// Wrong options a Hint takes away on a multiple choice round, at most;
  /// one wrong option always stays.
  static const hintRemoves = 2;

  /// XP an adventure earns, won or lost (D-32): per right answer, per enemy
  /// beaten before the boss, and for the boss. Every [xpPerStudyPoint] XP
  /// also earns a study point, as in Streak Run.
  static const xpPerRight = 10;
  static const xpPerEnemy = 20;
  static const xpForBoss = 50;
  static const xpPerStudyPoint = 10;
}

/// A question as the boss asks it in a mode ([QuestionType]): the same
/// question can come as multiple choice, true or false, identification or
/// fill in the blanks, whatever its own type.
///
/// Picked rounds (multiple choice, true or false) have [options] and a
/// [correctIndex]; typed rounds (identification, fill in the blanks) are
/// checked against [answer]. A true or false round asks whether [claim] is
/// the answer; a fill-in round shows [pattern], the answer with some letters
/// hidden.
final class BossFightRound {
  const BossFightRound({
    required this.question,
    required this.mode,
    required this.answer,
    this.options = const [],
    this.correctIndex = 0,
    this.claim,
    this.pattern,
    this.removed = const {},
    this.hinted = false,
  });

  final Question question;
  final QuestionType mode;

  /// The right answer in words.
  final String answer;
  final List<String> options;
  final int correctIndex;

  /// The answer a true or false round asks about, when the question itself
  /// is not a true or false statement.
  final String? claim;

  /// The answer with hidden letters: on a fill-in round ("K_y_o_r_"), and
  /// on an identification round after a Hint.
  final String? pattern;

  /// Options a Hint took away (wrong ones only).
  final Set<int> removed;

  /// A Hint was cast on this round.
  final bool hinted;

  /// The round is answered by typing, not by picking.
  bool get isTyped =>
      mode == QuestionType.identification ||
      mode == QuestionType.fillInTheBlanks;

  /// [typed] answers this round, whatever its case and spacing.
  bool accepts(String typed) => QuizRun.sameAnswer(typed, answer);

  /// The right answer as the player should read it after a miss.
  String get correctText => isTyped ? answer : options[correctIndex];

  /// A Hint would make this round easier: not twice, not on true or false,
  /// not on two options, not on a fill-in pattern with nothing left to fill.
  bool get canHint {
    if (hinted) return false;
    return switch (mode) {
      QuestionType.trueOrFalse => false,
      QuestionType.multipleChoice => options.length > 2,
      QuestionType.identification => true,
      QuestionType.fillInTheBlanks =>
        BossFightRounds.hintedPatternOf(answer) != pattern,
    };
  }

  /// This round one step easier (D-32): multiple choice loses up to
  /// [BossFightRules.hintRemoves] wrong options, identification shows the
  /// letter pattern of a fill-in round, fill in the blanks fills half the
  /// blanks of each word. [random] picks the options to take away.
  BossFightRound withHint(Random random) {
    if (!canHint) return this;
    switch (mode) {
      case QuestionType.multipleChoice:
        final wrong = [
          for (var i = 0; i < options.length; i++)
            if (i != correctIndex) i,
        ]..shuffle(random);
        final take = min(BossFightRules.hintRemoves, wrong.length - 1);
        return _hinted(removed: wrong.take(take).toSet());
      case QuestionType.identification:
        return _hinted(pattern: BossFightRounds.patternOf(answer));
      case QuestionType.fillInTheBlanks:
        return _hinted(pattern: BossFightRounds.hintedPatternOf(answer));
      case QuestionType.trueOrFalse:
        return this;
    }
  }

  BossFightRound _hinted({Set<int>? removed, String? pattern}) =>
      BossFightRound(
        question: question,
        mode: mode,
        answer: answer,
        options: options,
        correctIndex: correctIndex,
        claim: claim,
        pattern: pattern ?? this.pattern,
        removed: removed ?? this.removed,
        hinted: true,
      );
}

/// Turns quiz questions into [BossFightRound]s of any mode.
///
/// [pool] is every answer of the quiz: a question whose own options give no
/// wrong choices (a typed one) borrows them from the other answers.
final class BossFightRounds {
  BossFightRounds(List<Question> questions)
    : pool = {
        for (final q in questions)
          if (q.type != QuestionType.trueOrFalse) answerOf(q),
      }.toList();

  final List<String> pool;

  static const trueLabel = 'True';
  static const falseLabel = 'False';

  /// The right answer of [q] in words.
  static String answerOf(Question q) {
    if (q.options.isEmpty) return '';
    return q.options[q.correctIndex.clamp(0, q.options.length - 1)];
  }

  /// [q]'s answer is short enough to type.
  static bool isTypeable(Question q) {
    final answer = answerOf(q).trim();
    if (answer.isEmpty || answer.length > BossFightRules.maxTypedLength) {
      return false;
    }
    return answer.split(RegExp(r'\s+')).length <= BossFightRules.maxTypedWords;
  }

  /// Wrong answers [q] can be mixed with: its own other options, or other
  /// answers of the quiz when it has none.
  List<String> wrongAnswersOf(Question q) {
    final answer = answerOf(q);
    bool differs(String s) => !QuizRun.sameAnswer(s, answer);
    final own = [
      for (var i = 0; i < q.options.length; i++)
        if (i != q.correctIndex && differs(q.options[i])) q.options[i],
    ];
    if (own.isNotEmpty) return own;
    return [
      for (final s in pool)
        if (differs(s)) s,
    ];
  }

  /// The modes [q] can be asked in. A true or false statement stays true or
  /// false; a long answer is never typed; a question with nothing to mix its
  /// answer with is never picked.
  Set<QuestionType> modesOf(Question q) {
    if (q.options.isEmpty) return const {};
    if (q.type == QuestionType.trueOrFalse) {
      return const {QuestionType.trueOrFalse};
    }
    final canPick = wrongAnswersOf(q).isNotEmpty;
    final canType = isTypeable(q);
    return {
      if (canPick) QuestionType.multipleChoice,
      if (canPick) QuestionType.trueOrFalse,
      if (canType) QuestionType.identification,
      if (canType) QuestionType.fillInTheBlanks,
    };
  }

  /// [q] asked in [mode], which must be one of [modesOf]. [random] picks
  /// the wrong choices, their order and the claim of a true or false round.
  BossFightRound roundOf(Question q, QuestionType mode, Random random) {
    final answer = answerOf(q);
    switch (mode) {
      case QuestionType.trueOrFalse:
        if (q.type == QuestionType.trueOrFalse) {
          return BossFightRound(
            question: q,
            mode: mode,
            answer: answer,
            options: q.options,
            correctIndex: q.correctIndex,
          );
        }
        final wrong = wrongAnswersOf(q);
        final honest = random.nextBool();
        final claim = honest ? answer : wrong[random.nextInt(wrong.length)];
        return BossFightRound(
          question: q,
          mode: mode,
          answer: answer,
          options: const [trueLabel, falseLabel],
          correctIndex: honest ? 0 : 1,
          claim: claim,
        );
      case QuestionType.multipleChoice:
        if (q.type == QuestionType.multipleChoice && q.options.length > 1) {
          return BossFightRound(
            question: q,
            mode: mode,
            answer: answer,
            options: q.options,
            correctIndex: q.correctIndex,
          );
        }
        final wrong = wrongAnswersOf(q)..shuffle(random);
        final options = [answer, ...wrong.take(BossFightRules.maxWrongOptions)]
          ..shuffle(random);
        return BossFightRound(
          question: q,
          mode: mode,
          answer: answer,
          options: options,
          correctIndex: options.indexOf(answer),
        );
      case QuestionType.identification:
        return BossFightRound(question: q, mode: mode, answer: answer);
      case QuestionType.fillInTheBlanks:
        return BossFightRound(
          question: q,
          mode: mode,
          answer: answer,
          pattern: patternOf(answer),
        );
    }
  }

  /// [answer] with every second character of each word hidden, so
  /// "Keyboard" reads "K_y_o_r_". Words of one or two characters are hidden
  /// whole; spaces and punctuation stay.
  static String patternOf(String answer) => _masked(answer, reveal: 0);

  /// [patternOf] after a Hint: the first half of each word's blanks
  /// (rounded down) filled in, so "K_y_o_r_" reads "Keybo_r_". A word with
  /// one blank keeps it.
  static String hintedPatternOf(String answer) => _masked(answer, reveal: 0.5);

  /// [answer] with [patternOf]'s characters hidden, but the first [reveal]
  /// share of them in each word (rounded down) shown.
  static String _masked(String answer, {required double reveal}) {
    final out = StringBuffer();
    for (final word in answer.trim().split(RegExp(r'\s+'))) {
      if (out.isNotEmpty) out.write(' ');
      final chars = word.runes.map(String.fromCharCode).toList();
      final short = chars.length <= 2;
      final hidden = [
        for (var i = 0; i < chars.length; i++)
          _letterOrDigit.hasMatch(chars[i]) && (short || i.isOdd),
      ];
      var shown = (hidden.where((h) => h).length * reveal).floor();
      for (var i = 0; i < chars.length; i++) {
        if (hidden[i] && shown > 0) {
          shown--;
          out.write(chars[i]);
        } else {
          out.write(hidden[i] ? blank : chars[i]);
        }
      }
    }
    return out.toString();
  }

  /// A hidden character of a [patternOf].
  static const blank = '_';

  static final _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);
}
