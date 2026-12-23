import '../../../data/models/quiz.dart';
import 'boss_fight_round.dart';

/// A round answered wrong (Boss Fight, Semester Rush) and what the player
/// answered, so the miss card and the results can set it beside the right
/// answer.
final class MissedRound {
  const MissedRound(this.round, {this.given});

  final BossFightRound round;

  /// The option the player tapped or the text they typed (trimmed); null
  /// when the time ran out first.
  final String? given;
}

/// A question answered wrong (Streak Run, Streak Race, Quiz Battle) and
/// what the player answered, for the review of the missed questions.
final class MissedQuestion {
  const MissedQuestion(this.question, {this.given});

  final Question question;

  /// The option the player tapped or the text they typed (trimmed); null
  /// when the time ran out first.
  final String? given;
}

/// What the player answered on [round]: the text typed (trimmed) on a typed
/// round, else option [picked]; null without an answer.
String? givenOf(BossFightRound round, {int? picked, String typed = ''}) {
  if (round.isTyped) {
    final text = typed.trim();
    return text.isEmpty ? null : text;
  }
  if (picked == null || picked < 0 || picked >= round.options.length) {
    return null;
  }
  return round.options[picked];
}
