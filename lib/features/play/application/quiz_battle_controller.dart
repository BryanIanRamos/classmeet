import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/quiz.dart';
import '../../../data/models/rush_request.dart';
import '../../../data/models/rush_room.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/rush_room_repository.dart';
import '../../profile/application/profile_providers.dart';
import 'bank_misses.dart';
import 'battle_cards.dart';
import 'boss_fight_round.dart';
import 'missed_answer.dart';
import 'quiz_run_controller.dart';

/// The rules of a Quiz Battle (D-37); its cards are in [BattleCardRules]
/// (D-40).
abstract final class QuizBattleRules {
  /// Hearts each: more than a Boss Fight's player, for the cards (D-40).
  static const hearts = BattleCardRules.hearts;

  /// The clock on a round, typed ones included.
  static const secondsPerRound = 20;

  /// After so many questions the battle ends: most hearts wins.
  static const maxRounds = 30;

  static const xpPerRight = 10;
  static const xpForWin = 50;
  static const xpPerStudyPoint = 10;
}

/// Who answered right first, once both had answered (or the clock ran
/// out). What the hit then did is the round's [BattleHit].
enum BattleOutcome {
  /// The user's answer hit: right, and first or alone.
  youHit,

  /// The friend's hit.
  rivalHit,

  /// Both right in the same second: nobody was faster.
  tie,

  /// Neither got it right.
  bothMissed,
}

/// How a Quiz Battle ended for the user.
enum BattleResult { won, lost, draw }

/// A card stop (D-40): both buy cards with their points and pick one to
/// play (or none), then both cards are revealed together.
final class BattleStop {
  const BattleStop({
    required this.no,
    required this.offers,
    required this.rivalOffers,
    this.free = false,
    this.bought = const {},
    this.play,
    this.ready = false,
    this.rivalIn = false,
    this.rivalBuys = const [],
    this.rivalPlay,
    this.revealed = false,
    this.myPlayed,
    this.rivalPlayed,
    this.hits = const [],
  });

  /// From 1.
  final int no;

  /// The user's offers, and the friend's.
  final List<BattleCard> offers;
  final List<BattleCard> rivalOffers;

  /// The first stop: one card of [BattleCardRules.freeCards], for nothing.
  final bool free;

  /// Which of [offers] the user bought.
  final Set<int> bought;

  /// The card the user will play; null keeps them all.
  final BattleCard? play;

  /// The user is done.
  final bool ready;

  /// The friend's choice is in (or their time ran out): what they bought
  /// and the card they play, kept hidden until the reveal.
  final bool rivalIn;
  final List<BattleCard> rivalBuys;
  final BattleCard? rivalPlay;

  /// Both cards are shown, and done.
  final bool revealed;

  /// The cards played, once [revealed].
  final BattleCard? myPlayed;
  final BattleCard? rivalPlayed;

  /// The Strikes' hits, once [revealed].
  final List<BattleHit> hits;

  /// What offer [i] costs the user.
  int priceOf(int i) => free ? 0 : offers[i].price;

  BattleStop copyWith({
    Set<int>? bought,
    bool? ready,
    bool? rivalIn,
    List<BattleCard>? rivalBuys,
    BattleCard? rivalPlay,
  }) => BattleStop(
    no: no,
    offers: offers,
    rivalOffers: rivalOffers,
    free: free,
    bought: bought ?? this.bought,
    play: play,
    ready: ready ?? this.ready,
    rivalIn: rivalIn ?? this.rivalIn,
    rivalBuys: rivalBuys ?? this.rivalBuys,
    rivalPlay: rivalPlay ?? this.rivalPlay,
  );

  /// This stop with [card] to play (null: none).
  BattleStop withPlay(BattleCard? card) => BattleStop(
    no: no,
    offers: offers,
    rivalOffers: rivalOffers,
    free: free,
    bought: bought,
    play: card,
    ready: ready,
    rivalIn: rivalIn,
    rivalBuys: rivalBuys,
    rivalPlay: rivalPlay,
  );

  /// This stop shown: the cards both played and the hits.
  BattleStop shown({
    required BattleCard? mine,
    required BattleCard? theirs,
    required List<BattleHit> hits,
  }) => BattleStop(
    no: no,
    offers: offers,
    rivalOffers: rivalOffers,
    free: free,
    bought: bought,
    play: play,
    ready: true,
    rivalIn: true,
    rivalBuys: rivalBuys,
    rivalPlay: rivalPlay,
    revealed: true,
    myPlayed: mine,
    rivalPlayed: theirs,
    hits: hits,
  );
}

/// Where a Quiz Battle stands (D-37, D-40): a card [stop] or the round both
/// answer, its clock, both answers once in, both sides ([me] and [rival]:
/// hearts, points, cards), and once [finished] the result.
final class QuizBattleState {
  const QuizBattleState({
    required this.rivalId,
    required this.rivalName,
    required this.round,
    this.roundNo = 1,
    this.me = const BattleSide(),
    this.rival = const BattleSide(),
    this.stop,
    this.secondsLeft = QuizBattleRules.secondsPerRound,
    this.typed = '',
    this.picked = noPick,
    this.myRight,
    this.mySeconds,
    this.rivalRight,
    this.rivalSeconds,
    this.outcome,
    this.myGain = 0,
    this.rivalGain = 0,
    this.hit,
    this.frozenMe = false,
    this.rivalFrozen = false,
    this.rivalRound,
    this.strikes = 0,
    this.lastHit,
    this.missed = const [],
    this.rivalLeft = false,
    this.finished = false,
    this.saved = false,
    this.saveFailed = false,
  });

  static const noPick = -1;

  final String rivalId;

  /// The friend's full name.
  final String rivalName;

  /// The round on screen (at a stop, the next one); null when the quiz has
  /// nothing to ask.
  final BossFightRound? round;

  /// The question's number, from 1 (at a stop, the next question's).
  final int roundNo;
  final BattleSide me;
  final BattleSide rival;

  /// The card stop on screen; null during a round.
  final BattleStop? stop;
  final int secondsLeft;

  /// The user's typed answer so far (a typed round).
  final String typed;

  /// The option the user tapped, or [noPick].
  final int picked;

  /// The user's answer: right, wrong, or null before it (false once the
  /// clock ran out).
  final bool? myRight;

  /// Seconds the user took; null without an answer.
  final int? mySeconds;
  final bool? rivalRight;
  final int? rivalSeconds;

  /// Set once both answers are in: the round is over.
  final BattleOutcome? outcome;

  /// Points each side earned this round.
  final int myGain;
  final int rivalGain;

  /// What the round's hit did; null when nobody was hit.
  final BattleHit? hit;

  /// The friend's Freeze: the user's answer unlocks late this round.
  final bool frozenMe;

  /// The user's Freeze on the friend this round.
  final bool rivalFrozen;

  /// The friend's round when their Hint made it easier; null: [round].
  final BossFightRound? rivalRound;

  /// Hits so far, for the arena's attack, and the last one.
  final int strikes;
  final BattleHit? lastHit;

  /// The questions the user got wrong or let run out, in order, with what
  /// they answered.
  final List<MissedQuestion> missed;

  /// What the user answered on the round on screen: the option tapped or
  /// the text typed (trimmed); null without an answer.
  String? get myGiven => mySeconds == null || round == null
      ? null
      : givenOf(round!, picked: picked, typed: typed);

  /// The friend left the room: the user wins.
  final bool rivalLeft;
  final bool finished;

  /// The XP and study points are in.
  final bool saved;
  final bool saveFailed;

  /// "Ara" for "Ara Dela Cruz".
  String get rivalFirstName => rivalName.split(' ').first;

  int get myHearts => me.hearts;
  int get rivalHearts => rival.hearts;
  int get myRightAnswers => me.rightAnswers;
  int get rivalRightAnswers => rival.rightAnswers;

  /// The last hit came from the user's side (a returned hit from the side
  /// that sent it back); null before any.
  bool? get lastHitByMe => lastHit == null ? null : !lastHit!.onMe;

  bool get atStop => stop != null;

  /// The round's answers are in.
  bool get revealed => outcome != null;

  /// A round's or a stop's result is on screen: the battle moves on after
  /// a moment.
  bool get showsResult => stop?.revealed ?? revealed;

  /// Seconds the user's answer stays locked by a Freeze.
  int get lockedSeconds => frozenMe
      ? max(
          0,
          secondsLeft -
              (QuizBattleRules.secondsPerRound - BattleCardRules.freezeSeconds),
        )
      : 0;

  /// The user can still answer the round.
  bool get canAnswer =>
      !finished &&
      stop == null &&
      round != null &&
      myRight == null &&
      !revealed &&
      lockedSeconds == 0;

  /// The user has answered and waits for the friend.
  bool get waiting =>
      stop == null && !revealed && myRight != null && rivalRight == null;

  /// Someone is out of hearts, or the rounds ran out: the battle ends after
  /// this round or stop.
  bool get endsHere =>
      rivalLeft ||
      myHearts == 0 ||
      rivalHearts == 0 ||
      (stop == null && revealed && roundNo >= QuizBattleRules.maxRounds);

  BattleResult get result {
    if (rivalLeft || myHearts > rivalHearts) return BattleResult.won;
    if (myHearts < rivalHearts) return BattleResult.lost;
    return BattleResult.draw;
  }

  int get xp =>
      myRightAnswers * QuizBattleRules.xpPerRight +
      (result == BattleResult.won ? QuizBattleRules.xpForWin : 0);
  int get studyPoints => xp ~/ QuizBattleRules.xpPerStudyPoint;

  QuizBattleState copyWith({
    BossFightRound? round,
    int? roundNo,
    BattleSide? me,
    BattleSide? rival,
    BattleStop? stop,
    int? secondsLeft,
    String? typed,
    int? picked,
    bool? myRight,
    int? mySeconds,
    bool? rivalRight,
    int? rivalSeconds,
    BattleOutcome? outcome,
    int? myGain,
    int? rivalGain,
    BattleHit? hit,
    int? strikes,
    BattleHit? lastHit,
    List<MissedQuestion>? missed,
    bool? rivalLeft,
    bool? finished,
    bool? saved,
    bool? saveFailed,
  }) => QuizBattleState(
    rivalId: rivalId,
    rivalName: rivalName,
    round: round ?? this.round,
    roundNo: roundNo ?? this.roundNo,
    me: me ?? this.me,
    rival: rival ?? this.rival,
    stop: stop ?? this.stop,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    typed: typed ?? this.typed,
    picked: picked ?? this.picked,
    myRight: myRight ?? this.myRight,
    mySeconds: mySeconds ?? this.mySeconds,
    rivalRight: rivalRight ?? this.rivalRight,
    rivalSeconds: rivalSeconds ?? this.rivalSeconds,
    outcome: outcome ?? this.outcome,
    myGain: myGain ?? this.myGain,
    rivalGain: rivalGain ?? this.rivalGain,
    hit: hit ?? this.hit,
    frozenMe: frozenMe,
    rivalFrozen: rivalFrozen,
    rivalRound: rivalRound,
    strikes: strikes ?? this.strikes,
    lastHit: lastHit ?? this.lastHit,
    missed: missed ?? this.missed,
    rivalLeft: rivalLeft ?? this.rivalLeft,
    finished: finished ?? this.finished,
    saved: saved ?? this.saved,
    saveFailed: saveFailed ?? this.saveFailed,
  );

  /// Question [roundNo] in [round] (or the stop before it, [stop]): the
  /// answers, the clock and the outcome cleared; the sides, the hits and
  /// the missed questions kept.
  QuizBattleState moveTo({
    required int roundNo,
    required BossFightRound round,
    BattleSide? me,
    BattleSide? rival,
    BattleStop? stop,
    bool frozenMe = false,
    bool rivalFrozen = false,
    BossFightRound? rivalRound,
  }) => QuizBattleState(
    rivalId: rivalId,
    rivalName: rivalName,
    round: round,
    roundNo: roundNo,
    me: me ?? this.me,
    rival: rival ?? this.rival,
    stop: stop,
    secondsLeft: stop == null
        ? QuizBattleRules.secondsPerRound
        : BattleCardRules.stopSeconds,
    frozenMe: frozenMe,
    rivalFrozen: rivalFrozen,
    rivalRound: rivalRound,
    strikes: strikes,
    lastHit: lastHit,
    missed: missed,
    rivalLeft: rivalLeft,
  );
}

/// Runs a Quiz Battle in the room [code] (D-37, D-40): the user against
/// the friend in the other seat, [QuizBattleRules.hearts] hearts each.
///
/// The match is a path of card stops and questions
/// ([BattleCardRules.stopBefore]): a stop, 3 questions, a stop, 2, a stop,
/// then 1 question between stops until someone is out of hearts, or for at
/// most [QuizBattleRules.maxRounds] questions. Each round asks both the
/// same question, in a type picked at random from those it can be asked in
/// (as a Boss Fight, D-32); the first right answer hits the other for a
/// heart, and when both are wrong nobody is hit. Answers earn points: both
/// right, 2 for the faster and 1 for the slower (2 each in the same
/// second); right alone, 2; wrong, nothing.
///
/// At a stop both buy from three offers with their points (the first stop:
/// one of Shield, Freeze and Hint, free), keep at most
/// [BattleCardRules.handLimit] cards and pick one to play, or none. When
/// both are done (or the stop's clock runs out) both cards are revealed
/// together: Shields, Reverses and the other cards first, Strikes last.
///
/// As in a Semester Rush match online (D-36), this phone runs the battle:
/// the friend's answers and card choices come as replies through the
/// [RushRoomRepository] (a stop is a `shop` request: their offers by name,
/// with a computer's choice in `suggested`; the reply's `buys` and `item`),
/// with the time they took set against the user's time on the clock; no
/// reply buys and plays nothing. The screen drives the clock with [tick]
/// and moves on with [next] once a round or stop is shown. A friend who
/// leaves loses. At the end the user earns XP (for right answers, and a
/// win) as study points; the match's points buy cards only.
class QuizBattleController extends AsyncNotifier<QuizBattleState> {
  QuizBattleController(this.code);

  final String code;

  late RushRoomRepository _rooms;

  /// The room's quiz.
  var _quizId = '';
  late Random _random;
  late BossFightRounds _rounds;
  late List<Question> _order;

  /// The round, and the stop, last put to the friend.
  int? _asked;
  int? _askedStop;

  @override
  Future<QuizBattleState> build() async {
    _asked = null;
    _askedStop = null;
    _rooms = ref.watch(rushRoomRepositoryProvider);
    _random = ref.watch(quizBattleRandomProvider);
    final room = await _rooms.watchRoom(code).first;
    _quizId = room.quizId;
    if (room.me == null) {
      throw RepositoryException('Not a player in room $code');
    }
    final rival = room.players.where((seat) => !seat.isMe).firstOrNull;
    if (rival == null) throw RepositoryException('No one to battle in $code');
    final questions = await ref
        .watch(quizRepositoryProvider)
        .fetchQuestions(room.quizId);
    _rounds = BossFightRounds(questions);
    _order = [
      for (final q in questions)
        if (_rounds.modesOf(q).isNotEmpty) q,
    ]..shuffle(_random);
    final watch = _rooms.watchRoom(code).listen(_onRoom, onError: (_) {});
    ref.onDispose(watch.cancel);
    listenSelf((_, next) {
      final battle = next.value;
      if (battle != null) _askRival(battle);
    });
    final start = QuizBattleState(
      rivalId: rival.id,
      rivalName: rival.name,
      round: null,
    );
    if (_order.isEmpty) return start;
    return _stopBefore(start, 1);
  }

  /// Round [n]'s question, through the quiz again and again, in a type
  /// it can be asked in.
  BossFightRound _roundAt(int n) {
    final q = _order[(n - 1) % _order.length];
    final modes = _rounds.modesOf(q).toList();
    return _rounds.roundOf(q, modes[_random.nextInt(modes.length)], _random);
  }

  /// The card stop before question [questionNo].
  QuizBattleState _stopBefore(QuizBattleState battle, int questionNo) {
    final free = questionNo == 1;
    return battle.moveTo(
      roundNo: questionNo,
      round: _roundAt(questionNo),
      stop: BattleStop(
        no: BattleCardRules.stopNoBefore(questionNo),
        free: free,
        offers: free
            ? BattleCardRules.freeCards
            : BattleCardRules.offersOf(_random),
        rivalOffers: free
            ? BattleCardRules.freeCards
            : BattleCardRules.offersOf(_random),
      ),
    );
  }

  /// Question [round] begins: Hints make it easier, Freezes lock answers.
  /// A Hint on a round that can't be made easier (true or false) waits for
  /// the next one.
  QuizBattleState _begin(
    QuizBattleState battle,
    int questionNo,
    BossFightRound round,
  ) {
    var me = battle.me;
    var rival = battle.rival;
    var mine = round;
    BossFightRound? theirs;
    if (me.hinted && round.canHint) {
      mine = round.withHint(_random);
      me = me.copyWith(hinted: false);
    }
    if (rival.hinted && round.canHint) {
      theirs = round.withHint(_random);
      rival = rival.copyWith(hinted: false);
    }
    return battle.moveTo(
      roundNo: questionNo,
      round: mine,
      me: me.copyWith(frozen: false),
      rival: rival.copyWith(frozen: false),
      frozenMe: me.frozen,
      rivalFrozen: rival.frozen,
      rivalRound: theirs,
    );
  }

  QuizBattleState? get _playing {
    final battle = state.value;
    if (battle == null || battle.finished || battle.round == null) {
      return null;
    }
    return battle;
  }

  /// The stop on screen while the user can still choose.
  (QuizBattleState, BattleStop)? get _choosing {
    final battle = _playing;
    final stop = battle?.stop;
    if (battle == null || stop == null || stop.ready || stop.revealed) {
      return null;
    }
    return (battle, stop);
  }

  void _put(QuizBattleState battle) => state = AsyncData(battle);

  int _secondsOf(QuizBattleState battle) =>
      QuizBattleRules.secondsPerRound - battle.secondsLeft;

  /// The user picks option [option] of a picked round.
  void answer(int option) {
    final battle = _playing;
    final round = battle?.round;
    if (battle == null || round == null || !battle.canAnswer) return;
    if (round.isTyped || option < 0 || option >= round.options.length) return;
    if (round.removed.contains(option)) return;
    _put(
      _resolved(
        battle.copyWith(
          picked: option,
          myRight: option == round.correctIndex,
          mySeconds: _secondsOf(battle),
        ),
      ),
    );
  }

  /// The user types [text] on a typed round.
  void type(String text) {
    final battle = _playing;
    if (battle == null || !battle.canAnswer) return;
    _put(battle.copyWith(typed: text));
  }

  /// The user sends the typed answer (not an empty one).
  void submit() {
    final battle = _playing;
    final round = battle?.round;
    if (battle == null || round == null || !battle.canAnswer) return;
    if (!round.isTyped || battle.typed.trim().isEmpty) return;
    _put(
      _resolved(
        battle.copyWith(
          myRight: QuizRun.sameAnswer(battle.typed, round.answer),
          mySeconds: _secondsOf(battle),
        ),
      ),
    );
  }

  /// Whether the user can buy offer [i] of the stop on screen: not bought
  /// yet, affordable, room in the hand, and one card at the free stop.
  bool canBuy(int i) {
    final (battle, stop) = _choosing ?? (null, null);
    if (battle == null || stop == null) return false;
    if (i < 0 || i >= stop.offers.length || stop.bought.contains(i)) {
      return false;
    }
    if (stop.free && stop.bought.isNotEmpty) return false;
    return !battle.me.handFull && stop.priceOf(i) <= battle.me.points;
  }

  /// The user buys offer [i] of the stop: it goes into the hand.
  void buy(int i) {
    if (!canBuy(i)) return;
    final (battle, stop) = _choosing!;
    final me = battle.me;
    _put(
      battle.copyWith(
        me: me.copyWith(
          points: me.points - stop.priceOf(i),
          hand: [...me.hand, stop.offers[i]],
        ),
        stop: stop.copyWith(bought: {...stop.bought, i}),
      ),
    );
  }

  /// The user picks [card] from the hand to play at this stop (null: play
  /// none). A card that would do nothing now can't be picked.
  void choose(BattleCard? card) {
    final (battle, stop) = _choosing ?? (null, null);
    if (battle == null || stop == null) return;
    if (card != null &&
        (!battle.me.hand.contains(card) ||
            !battle.me.canPlay(card, battle.rival))) {
      return;
    }
    _put(battle.copyWith(stop: stop.withPlay(card)));
  }

  /// The user is done at the stop; the cards show once the friend is too.
  void ready() {
    final (battle, stop) = _choosing ?? (null, null);
    if (battle == null || stop == null) return;
    _put(_shownIfDone(battle.copyWith(stop: stop.copyWith(ready: true))));
  }

  /// One second passes; at zero whoever has not answered missed it, and at
  /// a stop whoever has not chosen plays nothing new.
  void tick() {
    final battle = _playing;
    if (battle == null || battle.showsResult) return;
    final stop = battle.stop;
    if (stop != null && stop.ready && stop.rivalIn) return;
    final left = battle.secondsLeft - 1;
    if (left > 0) {
      _put(battle.copyWith(secondsLeft: left));
      return;
    }
    if (stop != null) {
      _put(
        _shownIfDone(
          battle.copyWith(
            secondsLeft: 0,
            stop: stop.copyWith(ready: true, rivalIn: true),
          ),
        ),
      );
      return;
    }
    _put(
      _resolved(
        battle.copyWith(
          secondsLeft: 0,
          myRight: battle.myRight ?? false,
          rivalRight: battle.rivalRight ?? false,
        ),
      ),
    );
  }

  /// Once a round or stop is shown: the next question, the next stop, or
  /// the results.
  Future<void> next() async {
    final battle = _playing;
    if (battle == null || !battle.showsResult) return;
    if (battle.endsHere) {
      await _finish(battle);
      return;
    }
    if (battle.stop != null) {
      _put(_begin(battle, battle.roundNo, battle.round!));
      return;
    }
    final no = battle.roundNo + 1;
    _put(
      BattleCardRules.stopBefore(no)
          ? _stopBefore(battle, no)
          : _begin(battle, no, _roundAt(no)),
    );
  }

  /// The user leaves the room in the middle of the battle and loses it,
  /// with no rewards.
  Future<void> leave() async {
    try {
      await _rooms.leave(code);
    } on RepositoryException {
      // They are leaving anyway.
    }
  }

  /// After the battle: the room opens again (the page then goes back to
  /// it); false when it could not, as when it closed.
  Future<bool> playAgain() async {
    try {
      await _rooms.playAgain(code);
      return true;
    } on RepositoryException {
      return false;
    }
  }

  /// [battle] with its outcome once both answers are in: points for both,
  /// and the faster right answer hits (twice with a Power strike), unless
  /// a Reverse sends it back or a Shield blocks it.
  QuizBattleState _resolved(QuizBattleState battle) {
    final mine = battle.myRight;
    final theirs = battle.rivalRight;
    if (mine == null || theirs == null || battle.revealed) return battle;
    final BattleOutcome outcome;
    if (mine && theirs) {
      final me = battle.mySeconds ?? QuizBattleRules.secondsPerRound;
      final them = battle.rivalSeconds ?? QuizBattleRules.secondsPerRound;
      outcome = me < them
          ? BattleOutcome.youHit
          : me > them
          ? BattleOutcome.rivalHit
          : BattleOutcome.tie;
    } else if (mine) {
      outcome = BattleOutcome.youHit;
    } else if (theirs) {
      outcome = BattleOutcome.rivalHit;
    } else {
      outcome = BattleOutcome.bothMissed;
    }
    final myGain = !mine
        ? BattleCardRules.pointsWrong
        : outcome == BattleOutcome.rivalHit
        ? BattleCardRules.pointsSecond
        : BattleCardRules.pointsFirst;
    final rivalGain = !theirs
        ? BattleCardRules.pointsWrong
        : outcome == BattleOutcome.youHit
        ? BattleCardRules.pointsSecond
        : BattleCardRules.pointsFirst;
    var me = battle.me.copyWith(
      points: battle.me.points + myGain,
      rightAnswers: battle.me.rightAnswers + (mine ? 1 : 0),
    );
    var rival = battle.rival.copyWith(
      points: battle.rival.points + rivalGain,
      rightAnswers: battle.rival.rightAnswers + (theirs ? 1 : 0),
    );
    BattleHit? hit;
    if (outcome == BattleOutcome.youHit) {
      (me, rival, hit) = BattleHit.land(
        attacker: me.copyWith(power: false),
        target: rival,
        byMe: true,
        hearts: me.power ? BattleCardRules.powerHits : 1,
      );
    } else if (outcome == BattleOutcome.rivalHit) {
      (rival, me, hit) = BattleHit.land(
        attacker: rival.copyWith(power: false),
        target: me,
        byMe: false,
        hearts: rival.power ? BattleCardRules.powerHits : 1,
      );
    }
    return battle.copyWith(
      outcome: outcome,
      me: me,
      rival: rival,
      myGain: myGain,
      rivalGain: rivalGain,
      hit: hit,
      strikes: hit == null ? null : battle.strikes + 1,
      lastHit: hit,
      missed: mine
          ? null
          : [
              ...battle.missed,
              MissedQuestion(battle.round!.question, given: battle.myGiven),
            ],
    );
  }

  /// [battle] with its stop shown once both are done: the friend's buys
  /// (those they could make), then both cards played, Strikes last.
  QuizBattleState _shownIfDone(QuizBattleState battle) {
    final stop = battle.stop;
    if (stop == null || !stop.ready || !stop.rivalIn || stop.revealed) {
      return battle;
    }
    var me = battle.me;
    var rival = battle.rival;
    // The friend's buys, checked as the user's are.
    final left = [...stop.rivalOffers];
    for (final card in stop.rivalBuys) {
      final price = stop.free ? 0 : card.price;
      final bought = stop.rivalOffers.length - left.length;
      if (!left.contains(card) ||
          rival.handFull ||
          price > rival.points ||
          (stop.free && bought > 0)) {
        continue;
      }
      left.remove(card);
      rival = rival.copyWith(
        points: rival.points - price,
        hand: [...rival.hand, card],
      );
    }
    final mine = stop.play != null && me.hand.contains(stop.play)
        ? stop.play
        : null;
    final theirs = stop.rivalPlay != null && rival.hand.contains(stop.rivalPlay)
        ? stop.rivalPlay
        : null;
    if (mine != null) me = me.without(mine);
    if (theirs != null) rival = rival.without(theirs);
    // Shields, Reverses and the rest before Strikes.
    if (mine != null && mine.guardsFirst) {
      (me, rival) = _effect(mine, me, rival);
    }
    if (theirs != null && theirs.guardsFirst) {
      (rival, me) = _effect(theirs, rival, me);
    }
    final hits = <BattleHit>[];
    if (mine == BattleCard.strike) {
      final BattleHit hit;
      (me, rival, hit) = BattleHit.land(
        attacker: me,
        target: rival,
        byMe: true,
        hearts: BattleCardRules.strikeHits,
        card: true,
      );
      hits.add(hit);
    }
    if (theirs == BattleCard.strike) {
      final BattleHit hit;
      (rival, me, hit) = BattleHit.land(
        attacker: rival,
        target: me,
        byMe: false,
        hearts: BattleCardRules.strikeHits,
        card: true,
      );
      hits.add(hit);
    }
    return battle.copyWith(
      me: me,
      rival: rival,
      stop: stop.shown(mine: mine, theirs: theirs, hits: hits),
      strikes: hits.isEmpty ? null : battle.strikes + hits.length,
      lastHit: hits.lastOrNull,
    );
  }

  /// [card] played by [side] against [other] (not a Strike): both after it.
  static (BattleSide, BattleSide) _effect(
    BattleCard card,
    BattleSide side,
    BattleSide other,
  ) => switch (card) {
    BattleCard.shield => (side.copyWith(shield: true), other),
    BattleCard.reverse => (side.copyWith(reverse: true), other),
    BattleCard.powerStrike => (side.copyWith(power: true), other),
    BattleCard.hint => (side.copyWith(hinted: true), other),
    BattleCard.freeze => (side, other.copyWith(frozen: true)),
    BattleCard.heal => (
      side.copyWith(
        hearts: min(
          side.hearts + BattleCardRules.healHearts,
          BattleCardRules.hearts,
        ),
      ),
      other,
    ),
    BattleCard.strike => (side, other),
  };

  void _askRival(QuizBattleState battle) {
    if (battle.finished || battle.round == null) return;
    final stop = battle.stop;
    if (stop != null) {
      if (stop.revealed || stop.rivalIn || _askedStop == stop.no) return;
      _askedStop = stop.no;
      unawaited(_askStop(battle, stop));
      return;
    }
    if (_asked == battle.roundNo) return;
    _asked = battle.roundNo;
    unawaited(_ask(battle));
  }

  /// The friend's reply, or null: none came, or they left ([gone]).
  Future<(RushReply?, bool)> _requestRival(RushRequest request) async {
    RushReply? reply;
    try {
      reply = await _rooms.request(code, request);
    } on RepositoryException {
      reply = null;
    }
    var gone = false;
    if (reply == null && ref.mounted) {
      try {
        final seat = (await _rooms.watchRoom(code).first).seatOf(
          request.playerId,
        );
        gone = seat == null || seat.state == RushSeatState.left;
      } on RepositoryException {
        // Counted as no answer.
      }
    }
    return (reply, gone);
  }

  Future<void> _askStop(QuizBattleState asked, BattleStop stop) async {
    final (buys, play) = BattleCardBot.choose(
      side: asked.rival,
      other: asked.me,
      offers: stop.rivalOffers,
      free: stop.free,
    );
    final (reply, gone) = await _requestRival(
      RushRequest(
        playerId: asked.rivalId,
        kind: RushRequestKind.shop,
        round: asked.roundNo,
        limit: const Duration(seconds: BattleCardRules.stopSeconds),
        options: [for (final card in stop.rivalOffers) card.name],
        suggested: RushReply(
          buys: [for (final card in buys) card.name],
          item: play?.name,
        ),
      ),
    );
    if (!ref.mounted) return;
    final battle = _playing;
    final now = battle?.stop;
    if (battle == null || now == null || now.no != stop.no || now.rivalIn) {
      return;
    }
    if (gone) {
      await _rivalLeft(battle);
      return;
    }
    _put(
      _shownIfDone(
        battle.copyWith(
          stop: now.copyWith(
            rivalIn: true,
            rivalBuys: [
              for (final name in reply?.buys ?? const <String>[])
                ?BattleCard.named(name),
            ],
            rivalPlay: BattleCard.named(reply?.item),
          ),
        ),
      ),
    );
  }

  Future<void> _ask(QuizBattleState asked) async {
    final roundNo = asked.roundNo;
    final round = asked.rivalRound ?? asked.round!;
    // A Hint takes options away: the friend sees only those left.
    final shown = [
      for (var i = 0; i < round.options.length; i++)
        if (!round.removed.contains(i)) i,
    ];
    final late = asked.rivalFrozen ? BattleCardRules.freezeSeconds : 0;
    final (reply, gone) = await _requestRival(
      RushRequest(
        playerId: asked.rivalId,
        kind: RushRequestKind.answer,
        round: roundNo,
        limit: Duration(seconds: QuizBattleRules.secondsPerRound - late),
        options: round.isTyped
            ? const []
            : [for (final i in shown) round.options[i]],
        difficulty: round.hinted ? 'easy' : null,
        typed: round.isTyped,
        correctOption: round.isTyped ? null : shown.indexOf(round.correctIndex),
        rightText: round.isTyped ? round.answer : null,
      ),
    );
    if (!ref.mounted) return;
    final battle = _playing;
    if (battle == null ||
        battle.stop != null ||
        battle.roundNo != roundNo ||
        battle.revealed) {
      return;
    }
    if (gone) {
      await _rivalLeft(battle);
      return;
    }
    final option = reply?.option;
    final right = reply == null
        ? false
        : round.isTyped
        ? QuizRun.sameAnswer(reply.text ?? '', round.answer)
        : option != null &&
              option >= 0 &&
              option < shown.length &&
              shown[option] == round.correctIndex;
    _put(
      _resolved(
        battle.copyWith(
          rivalRight: right,
          rivalSeconds: reply == null ? null : reply.took.inSeconds + late,
        ),
      ),
    );
  }

  void _onRoom(RushRoom room) {
    final battle = _playing;
    if (battle == null || battle.rivalLeft) return;
    if (room.seatOf(battle.rivalId)?.state == RushSeatState.left) {
      unawaited(_rivalLeft(battle));
    }
  }

  Future<void> _rivalLeft(QuizBattleState battle) =>
      _finish(battle.copyWith(rivalLeft: true));

  Future<void> _finish(QuizBattleState battle) async {
    final done = battle.copyWith(finished: true);
    _put(done);
    unawaited(bankMisses(ref, _quizId, done.missed.map((m) => m.question)));
    unawaited(_rooms.finish(code).then<void>((_) {}, onError: (_) {}));
    try {
      if (done.xp > 0) {
        await ref
            .read(walletRepositoryProvider)
            .earn(studyPoints: done.studyPoints, xp: done.xp);
        ref.invalidate(walletProvider);
      }
      if (!ref.mounted) return;
      _put(done.copyWith(saved: true));
    } on RepositoryException {
      if (!ref.mounted) return;
      _put(done.copyWith(saveFailed: true));
    }
  }
}

final quizBattleControllerProvider = AsyncNotifierProvider.autoDispose
    .family<QuizBattleController, QuizBattleState, String>(
      QuizBattleController.new,
    );

/// The battle's dice: the question order, each round's type and choices.
/// Tests seed it.
final quizBattleRandomProvider = Provider<Random>((_) => Random());
