import 'dart:math';

import '../../../data/models/quiz.dart';
import 'boss_fight_round.dart';
import 'semester_rush_board.dart';
import 'semester_rush_rules.dart';

/// The questions of a Semester Rush match (D-34), asked in the way a
/// difficulty asks them: true or false, multiple choice or typed, whatever
/// each question's own type (as in Boss Fight, [BossFightRounds]).
///
/// Questions come in a shuffled order. Each one asked goes to the back, so
/// every question is asked once before any comes again. A zone with a
/// category asks from it while it has a question for the difficulty, then
/// from the whole quiz.
final class RushDeck {
  RushDeck(List<Question> questions, Random random)
    : _rounds = BossFightRounds(questions),
      _random = random {
    _usable = [
      for (final q in questions)
        if (_rounds.modesOf(q).isNotEmpty) q,
    ];
    _order = [..._usable]..shuffle(random);
  }

  final BossFightRounds _rounds;
  final Random _random;
  late final List<Question> _usable;
  late final List<Question> _order;

  /// Questions that can be asked at all.
  int get length => _order.length;

  /// The categories of the questions in the quiz's order, for the board's
  /// zones.
  List<String> get categories => [for (final q in _usable) ?q.category];

  /// A match can be played: enough questions, and at least one difficulty.
  bool get isPlayable =>
      length >= RushRules.minQuestions && difficulties.isNotEmpty;

  /// The difficulties some question can be asked in.
  Set<RushDifficulty> get difficulties => {
    for (final d in RushDifficulty.values)
      if (_order.any((q) => _rounds.modesOf(q).contains(d.mode))) d,
  };

  /// The next question for [difficulty] in [zone]; null when no question
  /// can be asked that way.
  BossFightRound? draw(RushDifficulty difficulty, {RushZone? zone}) {
    bool fits(Question q) => _rounds.modesOf(q).contains(difficulty.mode);
    final category = zone?.category;
    final index = [
      if (category != null)
        _order.indexWhere((q) => q.category == category && fits(q)),
      _order.indexWhere(fits),
    ].firstWhere((i) => i >= 0, orElse: () => -1);
    if (index < 0) return null;
    final q = _order.removeAt(index);
    _order.add(q);
    return _rounds.roundOf(q, difficulty.mode, _random);
  }
}
