import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import 'boss_fight_round.dart';

/// Where a fight stands after each answer.
enum BossFightPhase {
  /// A round waits for the player's answer.
  answering,

  /// The answer was right: the player's fighter hit the boss, and the boss
  /// changed the mode of the next rounds.
  playerHit,

  /// The answer was wrong: the boss hit the player; the mode stays.
  bossHit,

  /// The boss is out of hearts.
  won,

  /// The player is out of hearts.
  lost,
}

/// A Boss Fight on a quiz: the round on screen, both sides' hearts, the
/// mode the boss asks in, and what was answered so far.
final class BossFightState {
  const BossFightState({
    required this.questions,
    this.round,
    this.mode = QuestionType.multipleChoice,
    this.playerHearts = BossFightRules.playerHearts,
    this.bossHearts = BossFightRules.bossHearts,
    this.phase = BossFightPhase.answering,
    this.picked,
    this.typed = '',
    this.rights = 0,
    this.missed = const [],
    this.modesFaced = const {},
    this.strikes = 0,
    this.deck = const [],
  });

  /// The quiz's questions that can be asked in at least one mode.
  final List<Question> questions;

  /// The round on screen; null when [questions] is empty.
  final BossFightRound? round;

  /// The mode of the next rounds. After a hit it is already the new one,
  /// while [round] still shows the old.
  final QuestionType mode;
  final int playerHearts;
  final int bossHearts;
  final BossFightPhase phase;

  /// The option tapped on a picked round.
  final int? picked;

  /// The answer typed on a typed round.
  final String typed;

  /// Right answers so far.
  final int rights;

  /// The rounds answered wrong, in order.
  final List<BossFightRound> missed;

  /// Every mode a round came in.
  final Set<QuestionType> modesFaced;

  /// Attacks so far, by either side: the arena plays one animation for each.
  final int strikes;

  /// Indices of [questions] not asked yet in this pass through the quiz.
  final List<int> deck;

  bool get isEmpty => round == null;

  /// The round on screen has its answer.
  bool get answered =>
      phase == BossFightPhase.playerHit || phase == BossFightPhase.bossHit;

  bool get finished =>
      phase == BossFightPhase.won || phase == BossFightPhase.lost;

  bool get canAnswer => round != null && phase == BossFightPhase.answering;

  /// A typed round can be sent.
  bool get canSubmit => canAnswer && round!.isTyped && typed.trim().isNotEmpty;

  /// The last answer ends the fight: [BossFightController.next] shows the
  /// results.
  bool get isFinalBlow => answered && (bossHearts == 0 || playerHearts == 0);

  /// The boss asks the next rounds in another mode than the one on screen.
  bool get modeChanged => round != null && mode != round!.mode;

  BossFightState copyWith({
    BossFightRound? round,
    QuestionType? mode,
    int? playerHearts,
    int? bossHearts,
    BossFightPhase? phase,
    int? picked,
    bool clearPicked = false,
    String? typed,
    int? rights,
    List<BossFightRound>? missed,
    Set<QuestionType>? modesFaced,
    int? strikes,
    List<int>? deck,
  }) => BossFightState(
    questions: questions,
    round: round ?? this.round,
    mode: mode ?? this.mode,
    playerHearts: playerHearts ?? this.playerHearts,
    bossHearts: bossHearts ?? this.bossHearts,
    phase: phase ?? this.phase,
    picked: clearPicked ? null : picked ?? this.picked,
    typed: typed ?? this.typed,
    rights: rights ?? this.rights,
    missed: missed ?? this.missed,
    modesFaced: modesFaced ?? this.modesFaced,
    strikes: strikes ?? this.strikes,
    deck: deck ?? this.deck,
  );
}

/// Runs a Boss Fight on a quiz's questions (D-31).
///
/// A right answer lets the player's fighter hit the boss (one heart), and
/// the boss answers by changing the mode: the next rounds come as another
/// of multiple choice, true or false, identification and fill in the
/// blanks. A wrong answer lets the boss hit the player (one heart), and the
/// mode stays. The fight ends when either side is out of hearts; the
/// questions come round again until then. [next] moves on after the screen
/// has shown a hit; [restart] fights again.
class BossFightController extends AsyncNotifier<BossFightState> {
  BossFightController(this.quizId);

  final String quizId;

  late BossFightRounds _rounds;
  late Random _random;

  /// Every mode at least one question can be asked in.
  late Set<QuestionType> _modes;

  @override
  Future<BossFightState> build() async {
    _random = ref.watch(bossFightRandomProvider);
    final all = await ref.watch(quizRepositoryProvider).fetchQuestions(quizId);
    _rounds = BossFightRounds(all);
    final questions = [
      for (final q in all)
        if (_rounds.modesOf(q).isNotEmpty) q,
    ];
    _modes = {for (final q in questions) ..._rounds.modesOf(q)};
    final empty = BossFightState(questions: questions);
    if (questions.isEmpty) return empty;
    final first = _modes.contains(QuestionType.multipleChoice)
        ? QuestionType.multipleChoice
        : _ordered(_modes).first;
    return _draw(empty.copyWith(mode: first));
  }

  /// [modes] in [QuestionType]'s order, so a fight is the same for the same
  /// random seed.
  static List<QuestionType> _ordered(Set<QuestionType> modes) => [
    for (final m in QuestionType.values)
      if (modes.contains(m)) m,
  ];

  /// The next round, in the state's mode: the first question of the deck
  /// that can be asked in it. A deck with none left starts the next pass.
  BossFightState _draw(BossFightState fight) {
    var deck = fight.deck;
    bool fits(int i) =>
        _rounds.modesOf(fight.questions[i]).contains(fight.mode);
    var at = deck.indexWhere(fits);
    if (at < 0) {
      deck = _newPass(fight);
      at = deck.indexWhere(fits);
    }
    final index = deck[at];
    final round = _rounds.roundOf(fight.questions[index], fight.mode, _random);
    return fight.copyWith(
      round: round,
      deck: [...deck]..removeAt(at),
      modesFaced: {...fight.modesFaced, fight.mode},
      phase: BossFightPhase.answering,
      clearPicked: true,
      typed: '',
    );
  }

  /// Every question in a new order; the one just asked goes last, so it
  /// never comes twice in a row when there are others.
  List<int> _newPass(BossFightState fight) {
    final deck = [for (var i = 0; i < fight.questions.length; i++) i]
      ..shuffle(_random);
    final last = fight.round?.question;
    if (last != null && deck.length > 1) {
      final at = deck.indexWhere((i) => identical(fight.questions[i], last));
      if (at >= 0) deck.add(deck.removeAt(at));
    }
    return deck;
  }

  /// Another mode than [current], when the quiz allows one.
  QuestionType _shuffle(QuestionType current) {
    final others = _ordered(_modes).where((m) => m != current).toList();
    if (others.isEmpty) return current;
    return others[_random.nextInt(others.length)];
  }

  BossFightState? get _answering {
    final fight = state.value;
    if (fight == null || !fight.canAnswer) return null;
    return fight;
  }

  /// Answers a picked round with option [option].
  void answer(int option) {
    final fight = _answering;
    if (fight == null || fight.round!.isTyped) return;
    if (option < 0 || option >= fight.round!.options.length) return;
    _resolve(
      fight.copyWith(picked: option),
      right: option == fight.round!.correctIndex,
    );
  }

  /// The text of a typed round's answer box.
  void type(String text) {
    final fight = _answering;
    if (fight == null || !fight.round!.isTyped) return;
    state = AsyncData(fight.copyWith(typed: text));
  }

  /// Sends a typed round's answer.
  void submit() {
    final fight = _answering;
    if (fight == null || !fight.canSubmit) return;
    _resolve(fight, right: fight.round!.accepts(fight.typed));
  }

  void _resolve(BossFightState fight, {required bool right}) {
    if (right) {
      final bossHearts = fight.bossHearts - 1;
      state = AsyncData(
        fight.copyWith(
          phase: BossFightPhase.playerHit,
          bossHearts: bossHearts,
          rights: fight.rights + 1,
          strikes: fight.strikes + 1,
          mode: bossHearts > 0 ? _shuffle(fight.mode) : fight.mode,
        ),
      );
    } else {
      state = AsyncData(
        fight.copyWith(
          phase: BossFightPhase.bossHit,
          playerHearts: fight.playerHearts - 1,
          missed: [...fight.missed, fight.round!],
          strikes: fight.strikes + 1,
        ),
      );
    }
  }

  /// After a hit: the next round, or the end of the fight.
  void next() {
    final fight = state.value;
    if (fight == null || !fight.answered) return;
    if (fight.bossHearts <= 0) {
      state = AsyncData(fight.copyWith(phase: BossFightPhase.won));
    } else if (fight.playerHearts <= 0) {
      state = AsyncData(fight.copyWith(phase: BossFightPhase.lost));
    } else {
      state = AsyncData(_draw(fight));
    }
  }

  /// Fights again: full hearts, a new order.
  void restart() => ref.invalidateSelf();
}

final bossFightControllerProvider = AsyncNotifierProvider.autoDispose
    .family<BossFightController, BossFightState, String>(
      BossFightController.new,
    );

/// The dice of a fight: the order of the questions, the wrong choices and
/// the boss's next mode. Tests seed it.
final bossFightRandomProvider = Provider<Random>((_) => Random());
