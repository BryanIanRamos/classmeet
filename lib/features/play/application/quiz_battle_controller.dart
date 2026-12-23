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
import 'boss_fight_round.dart';
import 'quiz_run_controller.dart';

/// The rules of a Quiz Battle (D-37): a Boss Fight against a friend.
abstract final class QuizBattleRules {
  /// Hearts each, as a Boss Fight's player.
  static const hearts = BossFightRules.playerHearts;

  /// The clock on a round, typed ones included.
  static const secondsPerRound = 20;

  /// After so many rounds the battle ends: most hearts wins.
  static const maxRounds = 30;

  static const xpPerRight = 10;
  static const xpForWin = 50;
  static const xpPerStudyPoint = 10;
}

/// What a round did once both had answered (or the clock ran out).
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

/// Where a Quiz Battle stands (D-37): the round both answer, its clock,
/// both answers once in, both sides' hearts, and once [finished] the
/// result.
final class QuizBattleState {
  const QuizBattleState({
    required this.rivalId,
    required this.rivalName,
    required this.round,
    this.roundNo = 1,
    this.myHearts = QuizBattleRules.hearts,
    this.rivalHearts = QuizBattleRules.hearts,
    this.secondsLeft = QuizBattleRules.secondsPerRound,
    this.typed = '',
    this.picked = noPick,
    this.myRight,
    this.mySeconds,
    this.rivalRight,
    this.rivalSeconds,
    this.outcome,
    this.strikes = 0,
    this.lastHitByMe,
    this.myRightAnswers = 0,
    this.rivalRightAnswers = 0,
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

  /// The round on screen; null when the quiz has nothing to ask.
  final BossFightRound? round;

  /// From 1.
  final int roundNo;
  final int myHearts;
  final int rivalHearts;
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

  /// Hits so far, for the arena's attack, and who struck last.
  final int strikes;
  final bool? lastHitByMe;
  final int myRightAnswers;
  final int rivalRightAnswers;

  /// The questions the user got wrong or let run out, in order.
  final List<Question> missed;

  /// The friend left the room: the user wins.
  final bool rivalLeft;
  final bool finished;

  /// The XP and study points are in.
  final bool saved;
  final bool saveFailed;

  /// "Ara" for "Ara Dela Cruz".
  String get rivalFirstName => rivalName.split(' ').first;

  bool get revealed => outcome != null;

  /// The user can still answer the round.
  bool get canAnswer =>
      !finished && round != null && myRight == null && !revealed;

  /// The user has answered and waits for the friend.
  bool get waiting => !revealed && myRight != null && rivalRight == null;

  /// Someone is out of hearts, or the rounds ran out: the battle ends after
  /// this round.
  bool get endsHere =>
      rivalLeft ||
      myHearts == 0 ||
      rivalHearts == 0 ||
      (revealed && roundNo >= QuizBattleRules.maxRounds);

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
    int? myHearts,
    int? rivalHearts,
    int? secondsLeft,
    String? typed,
    int? picked,
    bool? myRight,
    int? mySeconds,
    bool? rivalRight,
    int? rivalSeconds,
    BattleOutcome? outcome,
    int? strikes,
    bool? lastHitByMe,
    int? myRightAnswers,
    int? rivalRightAnswers,
    List<Question>? missed,
    bool? rivalLeft,
    bool? finished,
    bool? saved,
    bool? saveFailed,
  }) => QuizBattleState(
    rivalId: rivalId,
    rivalName: rivalName,
    round: round ?? this.round,
    roundNo: roundNo ?? this.roundNo,
    myHearts: myHearts ?? this.myHearts,
    rivalHearts: rivalHearts ?? this.rivalHearts,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    typed: typed ?? this.typed,
    picked: picked ?? this.picked,
    myRight: myRight ?? this.myRight,
    mySeconds: mySeconds ?? this.mySeconds,
    rivalRight: rivalRight ?? this.rivalRight,
    rivalSeconds: rivalSeconds ?? this.rivalSeconds,
    outcome: outcome ?? this.outcome,
    strikes: strikes ?? this.strikes,
    lastHitByMe: lastHitByMe ?? this.lastHitByMe,
    myRightAnswers: myRightAnswers ?? this.myRightAnswers,
    rivalRightAnswers: rivalRightAnswers ?? this.rivalRightAnswers,
    missed: missed ?? this.missed,
    rivalLeft: rivalLeft ?? this.rivalLeft,
    finished: finished ?? this.finished,
    saved: saved ?? this.saved,
    saveFailed: saveFailed ?? this.saveFailed,
  );

  /// A new round: the answers, the clock and the outcome cleared.
  QuizBattleState nextRound(BossFightRound round) => QuizBattleState(
    rivalId: rivalId,
    rivalName: rivalName,
    round: round,
    roundNo: roundNo + 1,
    myHearts: myHearts,
    rivalHearts: rivalHearts,
    strikes: strikes,
    lastHitByMe: lastHitByMe,
    myRightAnswers: myRightAnswers,
    rivalRightAnswers: rivalRightAnswers,
    missed: missed,
    rivalLeft: rivalLeft,
  );
}

/// Runs a Quiz Battle in the room [code] (D-37): the user against the
/// friend in the other seat, five hearts each. Each round asks both the
/// same question, in a type picked at random from those it can be asked in
/// (as a Boss Fight, D-32); the first right answer hits the other for a
/// heart, and when both are wrong nobody is hit. The questions come round
/// again until someone is out of hearts, or for at most
/// [QuizBattleRules.maxRounds] rounds.
///
/// As in a Semester Rush match online (D-36), this phone runs the battle:
/// the friend's answer comes as a reply through the [RushRoomRepository],
/// with the time they took, set against the user's time on the clock. The
/// screen drives the clock with [tick] and moves on with [next] once the
/// round is revealed. A friend who leaves loses. At the end the user earns
/// XP (for right answers, and a win) as study points.
class QuizBattleController extends AsyncNotifier<QuizBattleState> {
  QuizBattleController(this.code);

  final String code;

  late RushRoomRepository _rooms;
  late Random _random;
  late BossFightRounds _rounds;
  late List<Question> _order;

  /// The round last put to the friend.
  int? _asked;

  @override
  Future<QuizBattleState> build() async {
    _asked = null;
    _rooms = ref.watch(rushRoomRepositoryProvider);
    _random = ref.watch(quizBattleRandomProvider);
    final room = await _rooms.watchRoom(code).first;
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
    return QuizBattleState(
      rivalId: rival.id,
      rivalName: rival.name,
      round: _order.isEmpty ? null : _roundAt(1),
    );
  }

  /// Round [n]'s question, through the quiz again and again, in a type
  /// it can be asked in.
  BossFightRound _roundAt(int n) {
    final q = _order[(n - 1) % _order.length];
    final modes = _rounds.modesOf(q).toList();
    return _rounds.roundOf(q, modes[_random.nextInt(modes.length)], _random);
  }

  QuizBattleState? get _playing {
    final battle = state.value;
    if (battle == null || battle.finished || battle.round == null) {
      return null;
    }
    return battle;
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

  /// One second passes; at zero whoever has not answered missed it.
  void tick() {
    final battle = _playing;
    if (battle == null || battle.revealed) return;
    final left = battle.secondsLeft - 1;
    if (left > 0) {
      _put(battle.copyWith(secondsLeft: left));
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

  /// Once the round is revealed: the next round, or the results.
  Future<void> next() async {
    final battle = _playing;
    if (battle == null || !battle.revealed) return;
    if (battle.endsHere) {
      await _finish(battle);
      return;
    }
    _put(battle.nextRound(_roundAt(battle.roundNo + 1)));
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

  /// [battle] with its outcome once both answers are in: the faster right
  /// answer hits.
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
    final hit =
        outcome == BattleOutcome.youHit || outcome == BattleOutcome.rivalHit;
    return battle.copyWith(
      outcome: outcome,
      rivalHearts: outcome == BattleOutcome.youHit
          ? max(battle.rivalHearts - 1, 0)
          : null,
      myHearts: outcome == BattleOutcome.rivalHit
          ? max(battle.myHearts - 1, 0)
          : null,
      strikes: hit ? battle.strikes + 1 : null,
      lastHitByMe: hit ? outcome == BattleOutcome.youHit : null,
      myRightAnswers: mine ? battle.myRightAnswers + 1 : null,
      rivalRightAnswers: theirs ? battle.rivalRightAnswers + 1 : null,
      missed: mine ? null : [...battle.missed, battle.round!.question],
    );
  }

  void _askRival(QuizBattleState battle) {
    if (battle.finished || battle.round == null || _asked == battle.roundNo) {
      return;
    }
    _asked = battle.roundNo;
    unawaited(_ask(battle.roundNo, battle.round!));
  }

  Future<void> _ask(int roundNo, BossFightRound round) async {
    final id = state.value!.rivalId;
    RushReply? reply;
    try {
      reply = await _rooms.request(
        code,
        RushRequest(
          playerId: id,
          kind: RushRequestKind.answer,
          round: roundNo,
          limit: const Duration(seconds: QuizBattleRules.secondsPerRound),
          options: round.isTyped ? const [] : round.options,
          typed: round.isTyped,
          correctOption: round.isTyped ? null : round.correctIndex,
          rightText: round.isTyped ? round.answer : null,
        ),
      );
    } on RepositoryException {
      reply = null;
    }
    var gone = false;
    if (reply == null && ref.mounted) {
      try {
        final seat = (await _rooms.watchRoom(code).first).seatOf(id);
        gone = seat == null || seat.state == RushSeatState.left;
      } on RepositoryException {
        // Counted as no answer.
      }
    }
    if (!ref.mounted) return;
    final battle = _playing;
    if (battle == null || battle.roundNo != roundNo || battle.revealed) {
      return;
    }
    if (gone) {
      await _rivalLeft(battle);
      return;
    }
    final right = reply == null
        ? false
        : round.isTyped
        ? QuizRun.sameAnswer(reply.text ?? '', round.answer)
        : reply.option == round.correctIndex;
    _put(
      _resolved(
        battle.copyWith(rivalRight: right, rivalSeconds: reply?.took.inSeconds),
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
