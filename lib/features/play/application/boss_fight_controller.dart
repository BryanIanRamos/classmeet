import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/create.dart';
import '../../../data/models/quiz.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../profile/application/profile_providers.dart';
import 'bank_misses.dart';
import 'boss_fight_adventure.dart';
import 'boss_fight_round.dart';
import 'missed_answer.dart';

/// Where a Boss Fight adventure stands.
enum BossFightPhase {
  /// The map before the first fight: the path, the enemies, their hearts.
  ready,

  /// A round waits for the player's answer.
  answering,

  /// The answer was right: the player's fighter hit the enemy.
  playerHit,

  /// The answer was wrong (or the Hourglass ran out): the enemy hit back.
  enemyHit,

  /// An enemy before the boss is down: a heart back and a reward to pick.
  camp,

  /// The boss is out of hearts.
  won,

  /// The player is out of hearts.
  lost,
}

/// What the last answer did, for the outcome card and the arena.
final class BossFightOutcome {
  const BossFightOutcome({
    required this.right,
    this.damage = 0,
    this.armorBroken = false,
    this.powered = false,
    this.taken = 0,
    this.shielded = false,
    this.regenerated = false,
    this.charged = 0,
    this.switchedTo,
    this.anchored = false,
    this.timedOut = false,
  });

  final bool right;

  /// Hearts the enemy lost.
  final int damage;

  /// The enemy's armor took a hit and broke.
  final bool armorBroken;

  /// The player's Power strike was on: two hits instead of one.
  final bool powered;

  /// Hearts the player lost.
  final int taken;

  /// The player's shield took the enemy's hit.
  final bool shielded;

  /// The enemy got a heart back (Regenerate).
  final bool regenerated;

  /// Charge the answer gave.
  final int charged;

  /// The boss's new question type after this hit; null when it kept it.
  final QuestionType? switchedTo;

  /// The player's Anchor kept the boss's type on this hit.
  final bool anchored;

  /// The Hourglass ran out before an answer.
  final bool timedOut;
}

/// Marks a [BossFightState.copyWith] argument as not given, so a nullable
/// field can be cleared with an explicit null.
const Object _keep = Object();

/// A Boss Fight adventure on a quiz (D-32): the path of fights, the one in
/// progress, the round on screen, both sides' hearts, the player's charge,
/// spells and shields, the enemy's spells, and what was answered so far.
final class BossFightState {
  const BossFightState({
    required this.questions,
    this.modes = const {},
    this.stages = const [],
    this.stage = 0,
    this.round,
    this.mode = QuestionType.multipleChoice,
    this.playerHearts = BossFightRules.playerHearts,
    this.enemyHearts = 0,
    this.phase = BossFightPhase.ready,
    this.picked,
    this.typed = '',
    this.rights = 0,
    this.missed = const [],
    this.modesFaced = const {},
    this.strikes = 0,
    this.deck = const [],
    this.weakSpots = const [],
    this.turn = 0,
    this.charge = 0,
    this.known = PlayerSpell.starting,
    this.fresh,
    this.casts = 0,
    this.shield = false,
    this.powerStrike = false,
    this.anchor = false,
    this.armor = false,
    this.effect,
    this.secondsLeft,
    this.outcome,
    this.offers = const [],
    this.healed = 0,
    this.rewardFailed = false,
  });

  /// The quiz's questions that can be asked in at least one type.
  final List<Question> questions;

  /// Every type at least one question can be asked in.
  final Set<QuestionType> modes;

  /// The fights of the adventure, the boss last ([BossFightPlan]).
  final List<BossFightStage> stages;

  /// The fight in progress (or just won, at camp): an index of [stages].
  final int stage;

  /// The round on screen; null before the first fight.
  final BossFightRound? round;

  /// The type the enemy asks the next rounds in. After the boss switched it
  /// is already the new one, while [round] still shows the old.
  final QuestionType mode;
  final int playerHearts;

  /// Hearts of the enemy of [stage].
  final int enemyHearts;
  final BossFightPhase phase;

  /// The option tapped on a picked round.
  final int? picked;

  /// The answer typed on a typed round.
  final String typed;

  /// Right answers so far.
  final int rights;

  /// The rounds answered wrong, in order, with what the player answered.
  final List<MissedRound> missed;

  /// Every type a round came in.
  final Set<QuestionType> modesFaced;

  /// Attacks so far, by either side: the arena plays one animation each.
  final int strikes;

  /// Indices of [questions] not asked yet in this pass through the quiz.
  final List<int> deck;

  /// Indices of [questions] answered wrong and not asked again yet: the
  /// boss asks them first.
  final List<int> weakSpots;

  /// The round on screen's number in its fight, from 0: the enemy casts by
  /// it ([BossFightEnemy.spellAt]).
  final int turn;

  /// Charge for spells, from right answers.
  final int charge;

  /// The spells the player can cast, in the order learned.
  final List<PlayerSpell> known;

  /// The spell learned at the last camp: the bar marks it New until it is
  /// cast or the next camp comes.
  final PlayerSpell? fresh;

  /// Spells cast so far.
  final int casts;

  /// The next wrong answer costs no heart.
  final bool shield;

  /// The next right answer hits twice.
  final bool powerStrike;

  /// The boss keeps its type after the next right answer.
  final bool anchor;

  /// The enemy's armor is up: the next right answer only breaks it.
  final bool armor;

  /// The enemy's spell acting on the round on screen.
  final EnemySpell? effect;

  /// Seconds left to answer under the Hourglass; null with no timer.
  final int? secondsLeft;

  /// What the last answer did; null while a round waits.
  final BossFightOutcome? outcome;

  /// At camp: the spells to learn, one of them.
  final List<PlayerSpell> offers;

  /// At camp: hearts the rest gave back on arrival.
  final int healed;

  /// The XP and study points of a finished adventure could not be added.
  final bool rewardFailed;

  /// The quiz has nothing to ask.
  bool get isEmpty => stages.isEmpty;

  /// The fight in progress.
  BossFightStage get current => stages[stage];
  BossFightEnemy get enemy => current.enemy;

  /// The round on screen has its answer.
  bool get answered =>
      phase == BossFightPhase.playerHit || phase == BossFightPhase.enemyHit;

  bool get finished =>
      phase == BossFightPhase.won || phase == BossFightPhase.lost;

  bool get canAnswer => round != null && phase == BossFightPhase.answering;

  /// A typed round can be sent.
  bool get canSubmit => canAnswer && round!.isTyped && typed.trim().isNotEmpty;

  /// The last answer ends the fight in progress: [BossFightController.next]
  /// goes to camp, or to the results.
  bool get isFinalBlow => answered && (enemyHearts <= 0 || playerHearts <= 0);

  /// Enemies down so far, the boss included.
  int get defeated =>
      stage +
      (phase == BossFightPhase.camp || phase == BossFightPhase.won ? 1 : 0);

  /// XP earned so far: right answers, enemies beaten before the boss, and
  /// the boss ([BossFightRules.xpPerRight] and the rest).
  int get xp {
    if (isEmpty) return 0;
    final foes = min(defeated, stages.length - 1);
    return rights * BossFightRules.xpPerRight +
        foes * BossFightRules.xpPerEnemy +
        (phase == BossFightPhase.won ? BossFightRules.xpForBoss : 0);
  }

  /// Study points the [xp] converts to.
  int get studyPoints => xp ~/ BossFightRules.xpPerStudyPoint;

  /// The spell the enemy casts on the next round, shown while the player
  /// answers this one; null when it casts nothing or the fight is over.
  EnemySpell? get intent {
    if (isEmpty || !(canAnswer || answered) || isFinalBlow) return null;
    return enemy.spellAt(turn + 1);
  }

  /// The enemy's Silence is on the round on screen: no spells.
  bool get silenced => effect == EnemySpell.silence;

  /// [spell] can be cast now: while a round waits, not silenced, known,
  /// paid for, and of use.
  bool canCast(PlayerSpell spell) {
    if (!canAnswer || silenced || !known.contains(spell)) return false;
    if (charge < spell.cost) return false;
    return switch (spell) {
      PlayerSpell.shield => !shield,
      PlayerSpell.hint => round!.canHint,
      PlayerSpell.heal => playerHearts < BossFightRules.playerHearts,
      PlayerSpell.powerStrike => !powerStrike,
      PlayerSpell.anchor => current.isBoss && !anchor && modes.length > 1,
    };
  }

  BossFightState copyWith({
    int? stage,
    BossFightRound? round,
    QuestionType? mode,
    int? playerHearts,
    int? enemyHearts,
    BossFightPhase? phase,
    Object? picked = _keep,
    String? typed,
    int? rights,
    List<MissedRound>? missed,
    Set<QuestionType>? modesFaced,
    int? strikes,
    List<int>? deck,
    List<int>? weakSpots,
    int? turn,
    int? charge,
    List<PlayerSpell>? known,
    Object? fresh = _keep,
    int? casts,
    bool? shield,
    bool? powerStrike,
    bool? anchor,
    bool? armor,
    Object? effect = _keep,
    Object? secondsLeft = _keep,
    Object? outcome = _keep,
    List<PlayerSpell>? offers,
    int? healed,
    bool? rewardFailed,
  }) => BossFightState(
    questions: questions,
    modes: modes,
    stages: stages,
    stage: stage ?? this.stage,
    round: round ?? this.round,
    mode: mode ?? this.mode,
    playerHearts: playerHearts ?? this.playerHearts,
    enemyHearts: enemyHearts ?? this.enemyHearts,
    phase: phase ?? this.phase,
    picked: identical(picked, _keep) ? this.picked : picked as int?,
    typed: typed ?? this.typed,
    rights: rights ?? this.rights,
    missed: missed ?? this.missed,
    modesFaced: modesFaced ?? this.modesFaced,
    strikes: strikes ?? this.strikes,
    deck: deck ?? this.deck,
    weakSpots: weakSpots ?? this.weakSpots,
    turn: turn ?? this.turn,
    charge: charge ?? this.charge,
    known: known ?? this.known,
    fresh: identical(fresh, _keep) ? this.fresh : fresh as PlayerSpell?,
    casts: casts ?? this.casts,
    shield: shield ?? this.shield,
    powerStrike: powerStrike ?? this.powerStrike,
    anchor: anchor ?? this.anchor,
    armor: armor ?? this.armor,
    effect: identical(effect, _keep) ? this.effect : effect as EnemySpell?,
    secondsLeft: identical(secondsLeft, _keep)
        ? this.secondsLeft
        : secondsLeft as int?,
    outcome: identical(outcome, _keep)
        ? this.outcome
        : outcome as BossFightOutcome?,
    offers: offers ?? this.offers,
    healed: healed ?? this.healed,
    rewardFailed: rewardFailed ?? this.rewardFailed,
  );
}

/// Runs a Boss Fight adventure on a quiz's questions (D-31, D-32).
///
/// The map shows the path ([BossFightPlan]); [start] begins the first
/// fight. Each enemy asks in its own type; the boss starts in the hardest
/// and switches the type after every right answer (unless anchored), and
/// asks the questions missed on the way first. A right answer hits the
/// enemy and charges spells; a wrong one lets the enemy hit back. The
/// enemy casts its spells on a fixed beat and shows each one a round ahead.
/// An enemy down before the boss leads to camp: a heart back, then [learn]
/// a spell or [rest]. The adventure ends when the boss or the player is out
/// of hearts. [next] moves on after a hit; [restart] goes back to the map.
class BossFightController extends AsyncNotifier<BossFightState> {
  BossFightController(this.args);

  /// The quiz, and how hard the fight is (D-37).
  final BossFightArgs args;

  String get quizId => args.quizId;

  late BossFightRounds _rounds;
  late Random _random;

  @override
  Future<BossFightState> build() async {
    _random = ref.watch(bossFightRandomProvider);
    final all = await ref.watch(quizRepositoryProvider).fetchQuestions(quizId);
    _rounds = BossFightRounds(all);
    final (:questions, :modes) = bossFightPoolOf(all, _rounds);
    return BossFightState(
      questions: questions,
      modes: modes,
      stages: BossFightPlan.of(
        questionCount: questions.length,
        modes: modes,
        level: args.level,
      ),
    );
  }

  /// From the map: the first fight.
  void start() {
    final fight = state.value;
    if (fight == null || fight.isEmpty) return;
    if (fight.phase != BossFightPhase.ready) return;
    state = AsyncData(_enter(fight, 0));
  }

  /// Fight [stage]: its enemy at full hearts, in its type, with no armor.
  BossFightState _enter(BossFightState fight, int stage) {
    final next = fight.stages[stage];
    return _draw(
      fight.copyWith(
        stage: stage,
        enemyHearts: next.hearts,
        mode: next.mode,
        turn: -1,
        armor: false,
        offers: const [],
        healed: 0,
      ),
    );
  }

  /// [modes] in [QuestionType]'s order, so a fight is the same for the same
  /// random seed.
  static List<QuestionType> _ordered(Set<QuestionType> modes) => [
    for (final m in QuestionType.values)
      if (modes.contains(m)) m,
  ];

  /// The next round of the fight, and the enemy's spell on it. The boss
  /// asks a missed question first; otherwise the deck gives the first
  /// question that can be asked in the fight's type (a deck with none left
  /// starts the next pass). Under Blind the question must be one that can
  /// be typed; when the quiz has none the Blind does nothing.
  BossFightState _draw(BossFightState fight) {
    final turn = fight.turn + 1;
    var effect = fight.enemy.spellAt(turn);
    final last = fight.round?.question;
    Set<QuestionType> modesAt(int i) => _rounds.modesOf(fight.questions[i]);
    bool fits(int i, {required bool typed}) =>
        modesAt(i).contains(fight.mode) &&
        (!typed || modesAt(i).contains(QuestionType.identification));
    bool fresh(int i) => !identical(fight.questions[i], last);
    // The first fitting question of [list], one other than the last asked
    // when there is one.
    int firstOf(List<int> list, {required bool typed}) {
      final at = list.indexWhere((i) => fits(i, typed: typed) && fresh(i));
      return at >= 0 ? at : list.indexWhere((i) => fits(i, typed: typed));
    }

    var deck = fight.deck;
    var weakSpots = fight.weakSpots;
    int? index;
    final tries = effect == EnemySpell.blind ? const [true, false] : [false];
    for (final typed in tries) {
      if (fight.current.isBoss) {
        final at = weakSpots.indexWhere(
          (i) => fits(i, typed: typed) && fresh(i),
        );
        if (at >= 0) {
          index = weakSpots[at];
          weakSpots = [...weakSpots]..removeAt(at);
          break;
        }
      }
      var at = firstOf(deck, typed: typed);
      if (at < 0) {
        final pass = _newPass(fight);
        at = firstOf(pass, typed: typed);
        if (at < 0) continue;
        deck = pass;
      }
      index = deck[at];
      deck = [...deck]..removeAt(at);
      break;
    }
    final question = fight.questions[index!];
    if (effect == EnemySpell.blind &&
        !modesAt(index).contains(QuestionType.identification)) {
      effect = null;
    }
    final mode = effect == EnemySpell.blind
        ? QuestionType.identification
        : fight.mode;
    return fight.copyWith(
      round: _rounds.roundOf(question, mode, _random),
      deck: deck,
      weakSpots: weakSpots,
      turn: turn,
      effect: effect,
      armor: fight.armor || effect == EnemySpell.armor,
      secondsLeft: effect == EnemySpell.hourglass
          ? BossFightRules.hourglassSeconds
          : null,
      modesFaced: {...fight.modesFaced, mode},
      phase: BossFightPhase.answering,
      picked: null,
      typed: '',
      outcome: null,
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

  /// Another type than the fight's, when the quiz allows one.
  QuestionType _switch(BossFightState fight) {
    final others = _ordered(fight.modes).where((m) => m != fight.mode).toList();
    if (others.isEmpty) return fight.mode;
    return others[_random.nextInt(others.length)];
  }

  BossFightState? get _answering {
    final fight = state.value;
    if (fight == null || !fight.canAnswer) return null;
    return fight;
  }

  /// Answers a picked round with option [option] (not one a Hint took).
  void answer(int option) {
    final fight = _answering;
    if (fight == null || fight.round!.isTyped) return;
    final round = fight.round!;
    if (option < 0 || option >= round.options.length) return;
    if (round.removed.contains(option)) return;
    _resolve(
      fight.copyWith(picked: option),
      right: option == round.correctIndex,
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

  /// One second of the Hourglass; at zero the round is missed.
  void tick() {
    final fight = _answering;
    final left = fight?.secondsLeft;
    if (fight == null || left == null) return;
    if (left > 1) {
      state = AsyncData(fight.copyWith(secondsLeft: left - 1));
    } else {
      _resolve(fight.copyWith(secondsLeft: 0), right: false, timedOut: true);
    }
  }

  /// Casts [spell] on the round on screen, when [BossFightState.canCast].
  void cast(PlayerSpell spell) {
    final fight = state.value;
    if (fight == null || !fight.canCast(spell)) return;
    final paid = fight.copyWith(
      charge: fight.charge - spell.cost,
      casts: fight.casts + 1,
      fresh: fight.fresh == spell ? null : fight.fresh,
    );
    state = AsyncData(switch (spell) {
      PlayerSpell.shield => paid.copyWith(shield: true),
      PlayerSpell.hint => paid.copyWith(round: fight.round!.withHint(_random)),
      PlayerSpell.heal => paid.copyWith(playerHearts: fight.playerHearts + 1),
      PlayerSpell.powerStrike => paid.copyWith(powerStrike: true),
      PlayerSpell.anchor => paid.copyWith(anchor: true),
    });
  }

  void _resolve(
    BossFightState fight, {
    required bool right,
    bool timedOut = false,
  }) {
    final round = fight.round!;
    if (right) {
      var hits = fight.powerStrike ? BossFightRules.powerStrikeHits : 1;
      if (fight.armor) hits--;
      final damage = min(hits, fight.enemyHearts);
      final enemyHearts = fight.enemyHearts - damage;
      final charged = min(
        BossFightRules.maxCharge - fight.charge,
        round.isTyped ? BossFightRules.typedCharge : BossFightRules.tapCharge,
      );
      final boss = fight.current.isBoss;
      final anchored = boss && enemyHearts > 0 && fight.anchor;
      final switches = boss && enemyHearts > 0 && !fight.anchor;
      final mode = switches ? _switch(fight) : fight.mode;
      state = AsyncData(
        fight.copyWith(
          phase: BossFightPhase.playerHit,
          enemyHearts: enemyHearts,
          powerStrike: false,
          armor: false,
          anchor: boss ? false : fight.anchor,
          charge: fight.charge + charged,
          rights: fight.rights + 1,
          strikes: fight.strikes + 1,
          mode: mode,
          outcome: BossFightOutcome(
            right: true,
            damage: damage,
            armorBroken: fight.armor,
            powered: fight.powerStrike,
            charged: charged,
            switchedTo: mode == fight.mode ? null : mode,
            anchored: anchored,
          ),
        ),
      );
    } else {
      final taken = fight.shield ? 0 : 1;
      final regenerated =
          fight.effect == EnemySpell.regenerate &&
          fight.enemyHearts < fight.current.hearts;
      final index = fight.questions.indexOf(round.question);
      state = AsyncData(
        fight.copyWith(
          phase: BossFightPhase.enemyHit,
          playerHearts: fight.playerHearts - taken,
          shield: false,
          enemyHearts: fight.enemyHearts + (regenerated ? 1 : 0),
          missed: [
            ...fight.missed,
            MissedRound(
              round,
              given: timedOut
                  ? null
                  : givenOf(round, picked: fight.picked, typed: fight.typed),
            ),
          ],
          weakSpots: fight.weakSpots.contains(index)
              ? fight.weakSpots
              : [...fight.weakSpots, index],
          strikes: fight.strikes + 1,
          outcome: BossFightOutcome(
            right: false,
            taken: taken,
            shielded: fight.shield,
            regenerated: regenerated,
            timedOut: timedOut,
          ),
        ),
      );
    }
  }

  /// After a hit: the next round, camp, or the end of the adventure.
  void next() {
    final fight = state.value;
    if (fight == null || !fight.answered) return;
    if (fight.enemyHearts <= 0 && fight.current.isBoss) {
      _finish(fight.copyWith(phase: BossFightPhase.won));
    } else if (fight.enemyHearts <= 0) {
      state = AsyncData(_camp(fight));
    } else if (fight.playerHearts <= 0) {
      _finish(fight.copyWith(phase: BossFightPhase.lost));
    } else {
      state = AsyncData(_draw(fight));
    }
  }

  /// Shows the results at once, then adds the adventure's XP and study
  /// points to the wallet (D-32), as Streak Run does; marks
  /// [BossFightState.rewardFailed] when they could not be added.
  void _finish(BossFightState done) {
    state = AsyncData(done);
    unawaited(
      bankMisses(ref, quizId, done.missed.map((m) => m.round.question)),
    );
    if (done.xp > 0) unawaited(_reward(done));
  }

  Future<void> _reward(BossFightState done) async {
    try {
      await ref
          .read(walletRepositoryProvider)
          .earn(studyPoints: done.studyPoints, xp: done.xp);
      if (ref.mounted) ref.invalidate(walletProvider);
    } on RepositoryException {
      if (!ref.mounted) return;
      final now = state.value;
      if (now == null || !now.finished) return;
      state = AsyncData(now.copyWith(rewardFailed: true));
    }
  }

  /// Camp after an enemy before the boss: a heart back on arrival, and the
  /// first two spells not learned yet to choose from (Anchor last, and only
  /// when the boss can switch types).
  BossFightState _camp(BossFightState fight) {
    final hearts = min(
      BossFightRules.playerHearts,
      fight.playerHearts + BossFightRules.campHeal,
    );
    final unknown = [
      for (final s in BossFightRules.campOrder)
        if (!fight.known.contains(s) &&
            (s != PlayerSpell.anchor || fight.modes.length > 1))
          s,
    ];
    return fight.copyWith(
      phase: BossFightPhase.camp,
      playerHearts: hearts,
      healed: hearts - fight.playerHearts,
      offers: unknown.take(BossFightRules.campOffers).toList(),
      fresh: null,
      effect: null,
      secondsLeft: null,
      armor: false,
    );
  }

  /// At camp: learns [spell], one of the offers, and goes on to the next
  /// fight.
  void learn(PlayerSpell spell) {
    final fight = state.value;
    if (fight == null || fight.phase != BossFightPhase.camp) return;
    if (!fight.offers.contains(spell)) return;
    state = AsyncData(
      _enter(
        fight.copyWith(known: [...fight.known, spell], fresh: spell),
        fight.stage + 1,
      ),
    );
  }

  /// At camp: rests for another heart instead of a spell, and goes on.
  void rest() {
    final fight = state.value;
    if (fight == null || fight.phase != BossFightPhase.camp) return;
    final hearts = min(
      BossFightRules.playerHearts,
      fight.playerHearts + BossFightRules.restHeal,
    );
    state = AsyncData(
      _enter(fight.copyWith(playerHearts: hearts), fight.stage + 1),
    );
  }

  /// Back to the map: full hearts, no spells learned, a new order.
  void restart() => ref.invalidateSelf();
}

/// A Boss Fight on a quiz at a level (D-37).
typedef BossFightArgs = ({String quizId, BossFightLevel level});

/// The questions of [all] a Boss Fight can ask, and the types they allow
/// together.
({List<Question> questions, Set<QuestionType> modes}) bossFightPoolOf(
  List<Question> all, [
  BossFightRounds? rounds,
]) {
  final r = rounds ?? BossFightRounds(all);
  final questions = [
    for (final q in all)
      if (r.modesOf(q).isNotEmpty) q,
  ];
  return (
    questions: questions,
    modes: {for (final q in questions) ...r.modesOf(q)},
  );
}

final bossFightControllerProvider = AsyncNotifierProvider.autoDispose
    .family<BossFightController, BossFightState, BossFightArgs>(
      BossFightController.new,
    );

/// The enemies' hearts in all of a quiz's Boss Fight at each level (the
/// setup's level line, D-37).
final bossFightHeartsProvider = FutureProvider.autoDispose
    .family<Map<BossFightLevel, int>, String>((ref, quizId) async {
      final all = await ref
          .watch(quizRepositoryProvider)
          .fetchQuestions(quizId);
      final (:questions, :modes) = bossFightPoolOf(all);
      return {
        for (final level in BossFightLevel.values)
          level: BossFightPlan.of(
            questionCount: questions.length,
            modes: modes,
            level: level,
          ).fold(0, (sum, stage) => sum + stage.hearts),
      };
    });

/// The dice of a fight: the order of the questions, the wrong choices and
/// the boss's next type. Tests seed it.
final bossFightRandomProvider = Provider<Random>((_) => Random());

/// Whether the Hourglass ticks by itself. Tests and renders turn it off and
/// call [BossFightController.tick] themselves.
final bossFightClockProvider = Provider<bool>((_) => true);

/// How long a power-up card that pops up by itself stays before it closes
/// (a tap closes it sooner); null = it waits for a tap. Tests that look at
/// a card set null.
final bossFightCardTimeProvider = Provider<Duration?>(
  (_) => BossFightRules.cardTime,
);
