import 'dart:math';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import 'boss_fight_round.dart';

/// Standard by question type (D-37): which questions a [QuizFormat] can ask,
/// and the questions as a run in that format asks them.
///
/// A question is turned with Boss Fight's rules ([BossFightRounds]): a true
/// or false statement stays true or false, a long answer is never typed,
/// and a question with nothing to mix its answer with is never picked. One
/// that the format can't ask is left out. [QuizFormat.all] asks each
/// question in a random type it allows (fill in the blanks too) and shuffles
/// their order; the other formats keep the quiz's order.
abstract final class QuizFormats {
  /// The question types [format] asks in.
  static Set<QuestionType> typesOf(QuizFormat format) => switch (format) {
    QuizFormat.trueOrFalse => const {QuestionType.trueOrFalse},
    QuizFormat.multipleChoice => const {QuestionType.multipleChoice},
    QuizFormat.identification => const {QuestionType.identification},
    QuizFormat.all => QuestionType.values.toSet(),
  };

  /// How many of [questions] [format] can ask.
  static int countOf(List<Question> questions, QuizFormat format) {
    final rounds = BossFightRounds(questions);
    final types = typesOf(format);
    return questions.where((q) => rounds.modesOf(q).any(types.contains)).length;
  }

  /// [questions] as a run in [format] asks them: turned into the format,
  /// those it can't ask left out. [seed] picks the wrong choices, the claims
  /// and (for [QuizFormat.all]) the types and the order, so the same seed
  /// gives the same run (a run resumed later matches its saved answers).
  static List<Question> turn(
    List<Question> questions,
    QuizFormat format,
    int seed,
  ) {
    final random = Random(seed);
    final rounds = BossFightRounds(questions);
    final types = typesOf(format);
    final turned = <Question>[];
    for (final q in questions) {
      final modes = [
        for (final mode in QuestionType.values)
          if (types.contains(mode) && rounds.modesOf(q).contains(mode)) mode,
      ];
      if (modes.isEmpty) continue;
      final mode = modes[random.nextInt(modes.length)];
      turned.add(_questionOf(rounds.roundOf(q, mode, random)));
    }
    if (format == QuizFormat.all) turned.shuffle(random);
    return turned;
  }

  /// A seed that stays the same for [id] on every run of the app (a
  /// [String.hashCode] may not): 32-bit FNV-1a.
  static int seedOf(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  /// [round] as a question of the run: picked rounds keep their options,
  /// typed ones have the answer as their only option (as a typed question
  /// as written has, [QuizRun.isTypedQuestion]).
  static Question _questionOf(BossFightRound round) {
    final q = round.question;
    return Question(
      id: q.id,
      prompt: q.prompt,
      category: q.category,
      type: round.mode,
      options: round.isTyped ? [round.answer] : round.options,
      correctIndex: round.isTyped ? 0 : round.correctIndex,
      explanation: q.explanation,
      sourceLabel: q.sourceLabel,
      topic: q.topic,
      claim: round.claim,
      pattern: round.pattern,
      code: q.code,
      codeLanguage: q.codeLanguage,
    );
  }
}
