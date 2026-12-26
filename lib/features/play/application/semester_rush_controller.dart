import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/rush_request.dart';
import '../../../data/models/rush_room.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/rush_room_repository.dart';
import '../../profile/application/profile_providers.dart';
import 'bank_misses.dart';
import 'boss_fight_round.dart';
import 'missed_answer.dart';
import 'semester_rush_board.dart';
import 'semester_rush_bots.dart';
import 'semester_rush_deck.dart';
import 'semester_rush_match.dart';
import 'semester_rush_rules.dart';

/// How a Semester Rush match is set up (D-34): the quiz, the length and a
/// level for each computer classmate (1 to 5) for practice, or an online
/// room (D-36), whose seats and length make the match.
final class RushSetup {
  const RushSetup({
    required this.quizId,
    this.length = RushLength.quick,
    this.classmates = defaultClassmates,
    this.roomCode,
  });

  /// Three Sophomores.
  static const defaultClassmates = [
    RushLevel.sophomore,
    RushLevel.sophomore,
    RushLevel.sophomore,
  ];

  final String quizId;
  final RushLength length;
  final List<RushLevel> classmates;

  /// The room of an online match; null for practice.
  final String? roomCode;

  bool get isOnline => roomCode != null;

  /// A setup from a route's query (`length=full&classmates=senior,freshman`,
  /// or `room=QZ7M4`); unknown or missing values fall back to the defaults.
  factory RushSetup.fromQuery(String quizId, Map<String, String> query) {
    final length = RushLength.values.where((l) => l.name == query[lengthKey]);
    final levels = [
      for (final name in (query[classmatesKey] ?? '').split(','))
        ...RushLevel.values.where((l) => l.name == name),
    ];
    const max = RushRules.maxPlayers - 1;
    final room = query[roomKey] ?? '';
    return RushSetup(
      quizId: quizId,
      length: length.isEmpty ? RushLength.quick : length.first,
      classmates: levels.isEmpty
          ? defaultClassmates
          : levels.take(max).toList(),
      roomCode: room.isEmpty ? null : room,
    );
  }

  static const lengthKey = 'length';
  static const classmatesKey = 'classmates';
  static const roomKey = 'room';

  Map<String, String> toQuery() => roomCode != null
      ? {roomKey: roomCode!}
      : {
          lengthKey: length.name,
          classmatesKey: [for (final l in classmates) l.name].join(','),
        };

  @override
  bool operator ==(Object other) =>
      other is RushSetup &&
      other.quizId == quizId &&
      other.length == length &&
      other.roomCode == roomCode &&
      other.classmates.length == classmates.length &&
      [
        for (var i = 0; i < classmates.length; i++)
          other.classmates[i] == classmates[i],
      ].every((same) => same);

  @override
  int get hashCode =>
      Object.hash(quizId, length, roomCode, Object.hashAll(classmates));
}

/// Where the match waits for the user.
enum RushPhase {
  /// The user's turn: use an item, then choose a difficulty.
  choosing,

  /// A question is on screen for the user ([RushState.ask]).
  answering,

  /// The question's answer is shown, with everyone's results (some may
  /// still be answering online).
  revealed,

  /// The user picks a rival or partner ([RushState.pick]).
  picking,

  /// An event card is shown ([RushState.card]).
  event,

  /// The Canteen is open to the user.
  shopping,

  /// What the turn did ([RushMatch.log] since [RushState.turnStart]).
  summary,

  /// Online: the match waits for other people ([RushState.waiting]).
  waiting,

  /// Someone else's turn begins: the board shows whose it is and what
  /// they chose for a moment ([RushPace.turnIntro]) before the question.
  starting,

  /// A token walks the board ([RushState.walk]) for a moment
  /// ([RushPace.waitOf]) before the space it stops on plays.
  moving,

  /// The match is over: standings, awards and rewards.
  finished,

  /// The quiz cannot be played: too few questions.
  unplayable,
}

/// Why a question is asked.
enum RushAskKind {
  /// The user's own turn.
  turn,

  /// A classmate's turn: the user studies along.
  along,
  examHall,
  duel,
  popQuiz,
  groupStudy,
  shortcut,
  extraCredit,
}

/// A question asked of the user, and what it is for.
final class RushAsk {
  const RushAsk({
    required this.round,
    required this.kind,
    required this.difficulty,
    this.seconds,
    this.index = 1,
    this.count = 1,
    this.otherId,
  });

  final BossFightRound round;
  final RushAskKind kind;
  final RushDifficulty difficulty;

  /// Seconds to answer; the difficulty's when null.
  final int? seconds;

  /// "Question [index] of [count]" (Exam Hall, Duel).
  final int index;
  final int count;

  /// The classmate whose turn it is (studying along), the rival (Duel) or
  /// the partner (Group Study).
  final String? otherId;

  int get timeLimit => seconds ?? difficulty.seconds;

  RushAsk withRound(BossFightRound round) => RushAsk(
    round: round,
    kind: kind,
    difficulty: difficulty,
    seconds: seconds,
    index: index,
    count: count,
    otherId: otherId,
  );
}

/// What the user picks a player for.
enum RushPick { duel, groupStudy }

/// What the match waits for other people to do (online).
enum RushWaitKind { choosing, answering, picking, shopping }

/// Whom the match waits for, for what, and the seconds they have left.
final class RushWait {
  const RushWait(this.kind, this.ids, this.secondsLeft);

  final RushWaitKind kind;
  final List<String> ids;
  final int secondsLeft;

  RushWait tick() => RushWait(kind, ids, max(0, secondsLeft - 1));
}

/// Why a token walks the board.
enum RushWalkKind {
  /// A right answer: the die total.
  right,

  /// A missed answer: one space.
  missed,

  /// The Free period event card's free roll.
  freePeriod,

  /// A right Shortcut answer: a jump to the next Exam Hall.
  shortcut,
}

/// A token's walk on the board: [playerId] from [from] over [path], the
/// spaces it lands on in turn (the last is its stop), one hop each; a
/// Shortcut jumps straight to its one space. [serial] tells walks apart,
/// so one right after another starts afresh.
final class RushWalk {
  const RushWalk({
    required this.serial,
    required this.playerId,
    required this.from,
    required this.path,
    required this.kind,
  });

  final int serial;
  final String playerId;
  final int from;
  final List<int> path;
  final RushWalkKind kind;

  /// The space the walk stops on.
  int get to => path.last;

  /// Spaces walked (a Shortcut's jump counts as one).
  int get steps => path.length;

  bool get jumps => kind == RushWalkKind.shortcut;
}

/// How long the match lets the user watch, so they can follow who moves
/// and how far: a token's hop from one space to the next (a long walk
/// hops faster, so it takes at most [longestWalk]), a Shortcut's jump, a
/// beat on the space it stops on, and the start of someone else's turn.
/// The board draws a walk in [moveOf]; the match goes on after
/// [waitOf]. Off ([RushPace.off]) when the clock is off, so tests and
/// renders step through at once.
final class RushPace {
  const RushPace({
    this.hop = const Duration(milliseconds: 320),
    this.longestWalk = const Duration(milliseconds: 2800),
    this.jump = const Duration(milliseconds: 800),
    this.land = const Duration(milliseconds: 700),
    this.turnIntro = const Duration(milliseconds: 1600),
  });

  static const off = RushPace(
    hop: Duration.zero,
    longestWalk: Duration.zero,
    jump: Duration.zero,
    land: Duration.zero,
    turnIntro: Duration.zero,
  );

  final Duration hop;
  final Duration longestWalk;
  final Duration jump;
  final Duration land;
  final Duration turnIntro;

  /// How long [walk]'s token is on the move.
  Duration moveOf(RushWalk walk) {
    if (walk.jumps) return jump;
    final all = hop * walk.steps;
    return all > longestWalk ? longestWalk : all;
  }

  /// How long the match waits on [walk]: the move, then a beat on the
  /// stop.
  Duration waitOf(RushWalk walk) {
    final move = moveOf(walk);
    return move == Duration.zero ? Duration.zero : move + land;
  }
}

/// A Semester Rush match as the user plays it (D-34).
final class RushState {
  const RushState({
    required this.match,
    required this.difficulties,
    this.phase = RushPhase.choosing,
    this.difficulty,
    this.rolls = const [],
    this.ask,
    this.picked,
    this.typed = '',
    this.right,
    this.timedOut = false,
    this.secondsLeft,
    this.others = const {},
    this.pick,
    this.card,
    this.turnStart = 0,
    this.missed = const [],
    this.rewardFailed = false,
    this.online = false,
    this.people = const {},
    this.away = const {},
    this.left = const {},
    this.waiting,
    this.stepSecondsLeft,
    this.walk,
  });

  /// The user's player id.
  static const you = 'you';

  final RushMatch match;

  /// The difficulties the quiz can be played at.
  final Set<RushDifficulty> difficulties;
  final RushPhase phase;

  /// The difficulty of this turn's question, and its die rolls (two with
  /// an Extra die).
  final RushDifficulty? difficulty;
  final List<int> rolls;

  /// The question on screen, or just answered.
  final RushAsk? ask;

  /// The option the user picked, or the answer they typed.
  final int? picked;
  final String typed;

  /// Whether the user answered right; null while answering.
  final bool? right;
  final bool timedOut;
  final int? secondsLeft;

  /// The other players' results on the same question: id → right, or null
  /// while they are still answering (online).
  final Map<String, bool?> others;
  final RushPick? pick;
  final RushEventCard? card;

  /// Where this turn's notes start in [RushMatch.log].
  final int turnStart;

  /// Questions the user missed and what they answered, for the review at
  /// the end.
  final List<MissedRound> missed;
  final bool rewardFailed;

  /// Online with other people (D-36): the user's steps have clocks.
  final bool online;

  /// The players who are people (not computers, not the user).
  final Set<String> people;

  /// People (the user too) a computer plays for: away until they are
  /// back, or gone for good.
  final Set<String> away;
  final Set<String> left;

  /// Whom the match waits for ([RushPhase.waiting]).
  final RushWait? waiting;

  /// Seconds left on the user's step (choosing, picking, the Canteen) or
  /// before the match goes on (an answer, an event card, a summary);
  /// null when it waits for the user (practice).
  final int? stepSecondsLeft;

  /// The token walking the board ([RushPhase.moving]), or the last walk.
  final RushWalk? walk;

  RushPlayer get me => match.player(you);
  bool get isYourTurn => match.active.id == you;

  /// A computer plays for the user until they say they are back.
  bool get youAreAway => away.contains(you);

  /// Everyone else has answered the question on screen.
  bool get allIn => others.values.every((right) => right != null);

  /// The die total a right answer moves.
  int get rollTotal => rolls.fold(0, (a, b) => a + b);

  /// What the match did this turn, oldest first.
  List<RushNote> get turnNotes => match.log.sublist(turnStart);

  bool get canSubmit =>
      phase == RushPhase.answering &&
      ask!.round.isTyped &&
      typed.trim().isNotEmpty;

  /// Notes can make the user's own question easier.
  bool get canUseNotes =>
      phase == RushPhase.answering &&
      ask!.kind == RushAskKind.turn &&
      match.canUse(RushItem.notes) &&
      ask!.round.canHint;

  /// XP and study points the match earns the user, once it is over.
  int get xp => match.xpOf(you);
  int get studyPoints => match.studyPointsOf(you);

  RushState copyWith({
    RushMatch? match,
    RushPhase? phase,
    Object? difficulty = _keep,
    List<int>? rolls,
    Object? ask = _keep,
    Object? picked = _keep,
    String? typed,
    Object? right = _keep,
    bool? timedOut,
    Object? secondsLeft = _keep,
    Map<String, bool?>? others,
    Object? pick = _keep,
    Object? card = _keep,
    int? turnStart,
    List<MissedRound>? missed,
    bool? rewardFailed,
    Set<String>? away,
    Set<String>? left,
    Object? waiting = _keep,
    Object? stepSecondsLeft = _keep,
    Object? walk = _keep,
  }) => RushState(
    match: match ?? this.match,
    difficulties: difficulties,
    phase: phase ?? this.phase,
    difficulty: identical(difficulty, _keep)
        ? this.difficulty
        : difficulty as RushDifficulty?,
    rolls: rolls ?? this.rolls,
    ask: identical(ask, _keep) ? this.ask : ask as RushAsk?,
    picked: identical(picked, _keep) ? this.picked : picked as int?,
    typed: typed ?? this.typed,
    right: identical(right, _keep) ? this.right : right as bool?,
    timedOut: timedOut ?? this.timedOut,
    secondsLeft: identical(secondsLeft, _keep)
        ? this.secondsLeft
        : secondsLeft as int?,
    others: others ?? this.others,
    pick: identical(pick, _keep) ? this.pick : pick as RushPick?,
    card: identical(card, _keep) ? this.card : card as RushEventCard?,
    turnStart: turnStart ?? this.turnStart,
    missed: missed ?? this.missed,
    rewardFailed: rewardFailed ?? this.rewardFailed,
    online: online,
    people: people,
    away: away ?? this.away,
    left: left ?? this.left,
    waiting: identical(waiting, _keep) ? this.waiting : waiting as RushWait?,
    stepSecondsLeft: identical(stepSecondsLeft, _keep)
        ? this.stepSecondsLeft
        : stepSecondsLeft as int?,
    walk: identical(walk, _keep) ? this.walk : walk as RushWalk?,
  );

  static const _keep = Object();
}

/// Plays a Semester Rush match: against computer classmates (practice,
/// D-34), or online with the people of a room (D-36).
///
/// The match runs as one loop of turns written in order ([_run]); where it
/// needs the user it sets a [RushPhase] and waits for the matching call:
/// [useItem] and [choose] on their turn, [answer] (or [type] and [submit],
/// and [tick] each second) on a question, [next] after an answer, an event
/// card or a turn's summary, [pickPlayer] for a Duel or Group Study, and
/// [buy], [buyCredit] and [leaveCanteen] at the Canteen. Computers play at
/// once, though a token's walk and the start of someone else's turn stay
/// on screen a moment ([RushPace]). At the end the user's XP and study
/// points are added once.
///
/// Online, this phone runs the match (the host's, D-36): a person's turns,
/// picks, Canteen visits and answers come as replies to requests through
/// the [RushRoomRepository], each with a limit, while the user answers
/// along; a question ends as soon as everyone has answered. The user's own
/// steps have clocks ([RushRules]) whose end does the default. Whoever
/// lets [RushRules.missedTurnsForAway] own turns run out in a row is away
/// and a computer plays for them until they are back ([imBack] for the
/// user); a person who leaves is played by a computer to the end.
class SemesterRushController extends AsyncNotifier<RushState> {
  SemesterRushController(this.setup);

  final RushSetup setup;

  late Random _random;
  late RushDeck _deck;
  late RushPace _pace;

  /// Counts the walks, for [RushWalk.serial].
  var _walks = 0;

  /// Ends the hold on screen ([_hold]); cancelled when the match goes.
  Timer? _holding;

  /// The quiz the questions come from (the room's, in a room).
  var _quizId = '';
  Completer<Object?>? _waiting;

  /// Which build the loop belongs to, and the last build whose loop has
  /// started: a restart begins a new match only once its own state is in.
  int _build = 0;
  int _started = 0;

  // Online (D-36).
  RushRoomRepository? _rooms;
  String? _myId;
  bool _timed = false;
  final Set<String> _people = {};
  final Set<String> _away = {};
  final Set<String> _left = {};
  final Map<String, int> _missedTurns = {};

  /// Counts the questions put to the user, so a late answer from someone
  /// else fills in only the question it belongs to.
  int _asked = 0;

  @override
  Future<RushState> build() async {
    final build = ++_build;
    // The loop starts once this build's match is the state (not the last
    // match's, which a restart keeps while it loads).
    listenSelf((_, next) {
      if (_started == build || next.isLoading || !next.hasValue) return;
      if (next.requireValue.phase == RushPhase.unplayable) return;
      _started = build;
      scheduleMicrotask(() {
        if (ref.mounted && build == _build) unawaited(_run());
      });
    });
    _random = ref.watch(semesterRushRandomProvider);
    _pace = ref.watch(semesterRushPaceProvider);
    ref.onDispose(() => _holding?.cancel());
    _waiting = null;
    _people.clear();
    _away.clear();
    _left.clear();
    _missedTurns.clear();
    _timed = false;
    _rooms = null;

    var quizId = setup.quizId;
    var length = setup.length;
    final List<RushPlayer> players;
    final code = setup.roomCode;
    if (code == null) {
      players = [
        const RushPlayer(id: RushState.you, name: 'You'),
        for (var i = 0; i < setup.classmates.length; i++)
          RushPlayer(
            id: 'classmate-$i',
            name: RushBots.names[i % RushBots.names.length],
            level: setup.classmates[i],
          ),
      ];
    } else {
      final rooms = ref.watch(rushRoomRepositoryProvider);
      _rooms = rooms;
      final room = await rooms.watchRoom(code).first;
      final mine = room.me;
      if (mine == null) {
        throw RepositoryException('Not a player in room $code');
      }
      _myId = mine.id;
      quizId = room.quizId;
      length = room.length;
      players = [
        for (final seat in room.players)
          if (seat.isMe)
            const RushPlayer(id: RushState.you, name: 'You')
          else
            RushPlayer(
              id: seat.id,
              name: seat.name.split(' ').first,
              level: seat.level,
            ),
      ];
      for (final seat in room.players) {
        if (!seat.isMe && !seat.isComputer) _people.add(seat.id);
      }
      _timed = _people.isNotEmpty;
      final changes = rooms.watchRoom(code).listen(_onRoom, onError: (_) {});
      ref.onDispose(changes.cancel);
    }

    _quizId = quizId;
    final questions = await ref
        .watch(quizRepositoryProvider)
        .fetchQuestions(quizId);
    _deck = RushDeck(questions, _random);
    final match = RushMatch.start(
      players: players,
      length: length,
      random: _random,
      categories: _deck.categories,
    );
    if (!_deck.isPlayable) {
      return RushState(
        match: match,
        difficulties: const {},
        phase: RushPhase.unplayable,
      );
    }
    return RushState(
      match: match,
      difficulties: _deck.difficulties,
      phase: RushPhase.summary,
      online: _timed,
      people: {..._people},
    );
  }

  RushState get _s => state.requireValue;

  void _put(RushState next) => state = AsyncData(next);

  void _update(RushMatch Function(RushMatch m) change) =>
      _put(_s.copyWith(match: change(_s.match)));

  /// Waits in [phase] until the user's call completes it.
  Future<T> _wait<T>() {
    final waiting = Completer<Object?>();
    _waiting = waiting;
    return waiting.future.then((value) => value as T);
  }

  /// Completes the wait when the match is in one of [phases].
  bool _resume(Set<RushPhase> phases, [Object? value]) {
    final waiting = _waiting;
    final now = state.value;
    if (waiting == null || waiting.isCompleted || now == null) return false;
    if (!phases.contains(now.phase)) return false;
    _waiting = null;
    _put(now.copyWith(stepSecondsLeft: null));
    waiting.complete(value);
    return true;
  }

  /// Waits for the user to go on from an answer, an event card or a turn's
  /// summary; online the match goes on by itself after a pause.
  Future<void> _continue() {
    if (_timed) {
      _put(_s.copyWith(stepSecondsLeft: RushRules.pauseSeconds));
    }
    return _wait<void>();
  }

  /// A step of the user's with [seconds] on its clock (online only).
  void _step(RushState next, int seconds) =>
      _put(next.copyWith(stepSecondsLeft: _timed ? seconds : null));

  // ── Who plays ──────────────────────────────────────────────────────────

  /// A computer plays for [id]: a computer classmate, or someone away or
  /// gone.
  bool _byComputer(String id) {
    if (_away.contains(id) || _left.contains(id)) return true;
    return id != RushState.you && !_people.contains(id);
  }

  /// [id] is a person at the table who plays for themselves now.
  bool _asPerson(String id) => _people.contains(id) && !_byComputer(id);

  /// The user plays for themselves now.
  bool get _userPlays => !_byComputer(RushState.you);

  void _onRoom(RushRoom room) {
    for (final seat in room.seats) {
      final id = seat.isMe ? RushState.you : seat.id;
      if (!seat.isMe && !_people.contains(id)) continue;
      switch (seat.state) {
        case RushSeatState.left:
          _left.add(id);
        case RushSeatState.away:
          _away.add(id);
        case RushSeatState.playing:
          _away.remove(id);
        case RushSeatState.invited ||
            RushSeatState.declined ||
            RushSeatState.joined ||
            RushSeatState.ready:
          break;
      }
    }
    // Not while a restart loads: the state is the last match's then.
    if (ref.mounted && state.hasValue && !state.isLoading) {
      _put(_s.copyWith(away: {..._away}, left: {..._left}));
    }
  }

  /// [id] let their own turn run out; true when they are away now.
  bool _missedTurn(String id) {
    final missed = (_missedTurns[id] ?? 0) + 1;
    _missedTurns[id] = missed;
    if (missed < RushRules.missedTurnsForAway) return false;
    _missedTurns[id] = 0;
    _away.add(id);
    _put(_s.copyWith(away: {..._away}));
    final seatId = id == RushState.you ? _myId : id;
    if (seatId != null) unawaited(_setAway(seatId, away: true));
    return true;
  }

  Future<void> _setAway(String seatId, {required bool away}) async {
    try {
      await _rooms?.setAway(setup.roomCode!, seatId, away: away);
    } on RepositoryException {
      // The match goes on; the room shows it at its next change.
    }
  }

  /// Asks a person and waits for the reply; null when none came in time
  /// or the room could not be reached.
  Future<RushReply?> _request(RushRequest request) async {
    try {
      return await _rooms!.request(setup.roomCode!, request);
    } on RepositoryException {
      return null;
    }
  }

  // ── The loop ───────────────────────────────────────────────────────────

  Future<void> _run() async {
    while (ref.mounted && state.hasValue) {
      final match = _s.match;
      if (match.finished) return _finish();
      _put(
        _s.copyWith(
          turnStart: match.log.length,
          difficulty: null,
          rolls: const [],
          ask: null,
          card: null,
          others: const {},
          waiting: null,
          walk: null,
        ),
      );
      await _turn();
      if (!ref.mounted) return;
      _put(_s.copyWith(phase: RushPhase.summary, waiting: null));
      await _continue();
      if (!ref.mounted) return;
      _update((m) => m.nextTurn(_random));
    }
  }

  /// The active player's turn: the user's, a person's or a computer's.
  Future<void> _turn() async {
    final id = _s.match.active.id;
    final chosen = id == RushState.you && _userPlays
        ? await _yourChoice()
        : _asPerson(id)
        ? await _personChoice(id)
        : _computerChoice();
    if (chosen == null || !ref.mounted) return;
    final (difficulty, asked) = chosen;
    final match = _s.match;
    final rolls = _rolls(difficulty);
    final round = _draw(difficulty, match.active.position);
    _put(_s.copyWith(difficulty: difficulty, rolls: rolls));
    final mine = id == RushState.you;
    if (!mine) {
      await _hold(_s.copyWith(phase: RushPhase.starting), _pace.turnIntro);
      if (!ref.mounted) return;
    }
    final answered = await _answers(
      RushAsk(
        round: round,
        kind: mine ? RushAskKind.turn : RushAskKind.along,
        difficulty: difficulty,
        otherId: mine ? null : id,
      ),
      [id, for (final p in match.rivalsOf(id)) p.id],
      difficultyOf: {id: asked},
    );
    if (answered == null) return;
    final (results, userAnswered) = answered;
    final right = results[id]!.$1;
    _update((m) {
      var next = m
          .answer(id, right: right)
          .earnMerits(id, right ? difficulty.merits : 0);
      for (final MapEntry(:key, :value) in results.entries) {
        if (key == id) continue;
        next = next
            .answer(key, right: value.$1)
            .earnMerits(key, value.$1 ? RushRules.studyAlongMerits : 0);
      }
      return next;
    });
    if (userAnswered) {
      await _continue();
      if (!ref.mounted) return;
    }
    await _moveAndPlay(right ? _s.rollTotal : 1, right: right);
  }

  /// The user's item and difficulty. Online, when the clock runs out:
  /// no item and Medium, or, the second time in a row, a computer plays
  /// for them from now on. Null when the match went away.
  Future<(RushDifficulty, RushDifficulty)?> _yourChoice() async {
    _step(_s.copyWith(phase: RushPhase.choosing), RushRules.chooseSeconds);
    final chosen = await _wait<RushDifficulty?>();
    if (!ref.mounted) return null;
    if (chosen != null) {
      _missedTurns[RushState.you] = 0;
      return (chosen, chosen);
    }
    if (_missedTurn(RushState.you)) return _computerChoice();
    final medium = _fallback(RushDifficulty.medium);
    return (medium, medium);
  }

  /// A person's item and difficulty, from their reply; with none, the
  /// default, or a computer's when they are away now.
  Future<(RushDifficulty, RushDifficulty)?> _personChoice(String id) async {
    final match = _s.match;
    final allowed = _s.difficulties;
    final item = RushBots.item(match);
    final suggested = _fallback(RushBots.difficulty(match, id, allowed));
    _put(
      _s.copyWith(
        phase: RushPhase.waiting,
        waiting: RushWait(RushWaitKind.choosing, [id], RushRules.chooseSeconds),
      ),
    );
    final reply = await _request(
      RushRequest(
        playerId: id,
        kind: RushRequestKind.turn,
        round: match.round,
        limit: const Duration(seconds: RushRules.chooseSeconds),
        options: [
          for (final d in RushDifficulty.values)
            if (allowed.contains(d)) d.name,
        ],
        suggested: RushReply(
          choice: suggested.name,
          item: item?.$1.name,
          target: item?.$2,
        ),
      ),
    );
    if (!ref.mounted) return null;
    _put(_s.copyWith(waiting: null));
    if (reply == null) {
      if (_left.contains(id) || _missedTurn(id)) return _computerChoice();
      final medium = _fallback(RushDifficulty.medium);
      return (medium, medium);
    }
    _missedTurns[id] = 0;
    var next = _s.match;
    final used = RushItem.values.asNameMap()[reply.item ?? ''];
    final difficulty = _fallback(
      RushDifficulty.values.asNameMap()[reply.choice ?? ''] ??
          RushDifficulty.medium,
    );
    var asked = difficulty;
    if (used == RushItem.notes) {
      if (difficulty != RushDifficulty.easy && next.canUse(RushItem.notes)) {
        next = next.use(RushItem.notes);
        asked = RushDifficulty.values[difficulty.index - 1];
      }
    } else if (used != null && next.canUse(used)) {
      final target = reply.target;
      final swapsWell =
          used != RushItem.swap || next.rivalsOf(id).any((p) => p.id == target);
      if (swapsWell) next = next.use(used, target: target);
    }
    _put(_s.copyWith(match: next));
    return (difficulty, asked);
  }

  /// A computer's item and difficulty for the active player (Notes make
  /// its question one step easier).
  (RushDifficulty, RushDifficulty) _computerChoice() {
    var match = _s.match;
    final id = match.active.id;
    final use = RushBots.item(match);
    if (use != null) match = match.use(use.$1, target: use.$2);
    final difficulty = _fallback(
      RushBots.difficulty(match, id, _s.difficulties),
    );
    var asked = difficulty;
    if (RushBots.usesNotes(match, difficulty)) {
      match = match.use(RushItem.notes);
      asked = RushDifficulty.values[difficulty.index - 1];
    }
    _put(_s.copyWith(match: match));
    return (difficulty, asked);
  }

  /// The active player moves [steps], plays the space they stop on, then
  /// the Canteen if they passed it.
  Future<void> _moveAndPlay(int steps, {required bool right}) async {
    final from = _s.match.active.position;
    _update((m) {
      final moved = m.move(steps);
      return moved.note(
        RushNote(
          RushNoteKind.moved,
          m.active.id,
          amount: steps,
          at: moved.active.position,
          right: right,
        ),
      );
    });
    await _walk(
      from,
      RushBoard.path(from, steps),
      right ? RushWalkKind.right : RushWalkKind.missed,
    );
    if (!ref.mounted) return;
    await _space();
    if (!ref.mounted || !_s.match.passedCanteen) return;
    await _canteen();
  }

  /// Shows [next] for [time] (at once, with nothing shown, when the pace
  /// is off).
  Future<void> _hold(RushState next, Duration time) {
    if (time <= Duration.zero) return Future.value();
    _put(next);
    final held = Completer<void>();
    _holding = Timer(time, held.complete);
    return held.future;
  }

  /// The active player's token walks from [from] over [path] on the board
  /// (it is already at its stop in the match).
  Future<void> _walk(int from, List<int> path, RushWalkKind kind) {
    if (path.isEmpty) return Future.value();
    final walk = RushWalk(
      serial: ++_walks,
      playerId: _s.match.active.id,
      from: from,
      path: path,
      kind: kind,
    );
    return _hold(
      _s.copyWith(phase: RushPhase.moving, walk: walk),
      _pace.waitOf(walk),
    );
  }

  // ── Spaces ─────────────────────────────────────────────────────────────

  Future<void> _space() async {
    final match = _s.match;
    final id = match.active.id;
    switch (RushBoard.spaceAt(match.active.position)) {
      case RushSpace.examHall:
        await _examHall(id);
      case RushSpace.duel:
        final rival = await _pickFor(id, RushPick.duel);
        if (rival != null) await _duel(id, rival);
      case RushSpace.popQuiz:
        await _popQuiz();
      case RushSpace.groupStudy:
        final partner = await _pickFor(id, RushPick.groupStudy);
        if (partner != null) await _groupStudy(id, partner);
      case RushSpace.event:
        await _event(id);
      case RushSpace.shortcut:
        await _shortcut(id);
      case RushSpace.enrollment || RushSpace.study || RushSpace.canteen:
        break;
    }
  }

  Future<void> _examHall(String id) async {
    final difficulty = _fallback(RushDifficulty.medium);
    var rights = 0;
    for (var i = 1; i <= RushRules.examQuestions; i++) {
      final round = _draw(difficulty, _s.match.player(id).position);
      final right = await _answerOf(
        id,
        RushAsk(
          round: round,
          kind: RushAskKind.examHall,
          difficulty: difficulty,
          index: i,
          count: RushRules.examQuestions,
        ),
      );
      if (right == null) return;
      if (right) rights++;
    }
    _update((m) => m.examHall(id, rights));
  }

  Future<void> _duel(String a, String b) async {
    final difficulty = _fallback(RushDifficulty.medium);
    var aRights = 0, bRights = 0;
    var aTime = Duration.zero, bTime = Duration.zero;
    for (var i = 1; i <= RushRules.duelQuestions; i++) {
      final round = _draw(difficulty, _s.match.player(a).position);
      final answered = await _answers(
        RushAsk(
          round: round,
          kind: RushAskKind.duel,
          difficulty: difficulty,
          index: i,
          count: RushRules.duelQuestions,
          otherId: a == RushState.you ? b : a,
        ),
        [a, b],
      );
      if (answered == null) return;
      final (results, userAnswered) = answered;
      _update((m) {
        var next = m;
        for (final MapEntry(:key, :value) in results.entries) {
          next = next.answer(key, right: value.$1);
        }
        return next;
      });
      if (userAnswered) {
        await _continue();
        if (!ref.mounted) return;
      }
      if (results[a]!.$1) aRights++;
      if (results[b]!.$1) bRights++;
      aTime += results[a]!.$2;
      bTime += results[b]!.$2;
    }
    _update(
      (m) => m.duel(
        a,
        b,
        aRights: aRights,
        bRights: bRights,
        aTime: aTime,
        bTime: bTime,
      ),
    );
  }

  Future<void> _popQuiz() async {
    final difficulty = _fallback(RushDifficulty.medium);
    final round = _draw(difficulty, _s.match.active.position);
    final answered = await _answers(
      RushAsk(
        round: round,
        kind: RushAskKind.popQuiz,
        difficulty: difficulty,
        seconds: RushRules.popQuizSeconds,
      ),
      [for (final p in _s.match.players) p.id],
    );
    if (answered == null) return;
    final (results, userAnswered) = answered;
    _update((m) {
      var next = m;
      for (final MapEntry(:key, :value) in results.entries) {
        next = next.answer(key, right: value.$1);
      }
      return next.popQuiz({
        for (final MapEntry(:key, :value) in results.entries)
          if (value.$1) key: value.$2,
      });
    });
    if (userAnswered) await _continue();
  }

  Future<void> _groupStudy(String a, String b) async {
    final difficulty = _fallback(RushDifficulty.medium);
    final round = _draw(difficulty, _s.match.player(a).position);
    final answered = await _answers(
      RushAsk(
        round: round,
        kind: RushAskKind.groupStudy,
        difficulty: difficulty,
        otherId: a == RushState.you ? b : a,
      ),
      [a, b],
    );
    if (answered == null) return;
    final (results, userAnswered) = answered;
    _update((m) {
      var next = m;
      for (final MapEntry(:key, :value) in results.entries) {
        next = next.answer(key, right: value.$1);
      }
      return next.groupStudy(
        a,
        b,
        aRight: results[a]!.$1,
        bRight: results[b]!.$1,
      );
    });
    if (userAnswered) await _continue();
  }

  Future<void> _shortcut(String id) async {
    final difficulty = _fallback(RushDifficulty.hard);
    final round = _draw(difficulty, _s.match.player(id).position);
    final right = await _answerOf(
      id,
      RushAsk(round: round, kind: RushAskKind.shortcut, difficulty: difficulty),
    );
    if (right != true) return;
    final from = _s.match.active.position;
    final to = RushBoard.nextExamHall(from);
    _update((m) => m.jump(to));
    await _walk(from, [to], RushWalkKind.shortcut);
    if (!ref.mounted) return;
    await _examHall(id);
  }

  Future<void> _event(String id) async {
    final (match, card) = _s.match.drawEvent(_random);
    _put(_s.copyWith(match: match, card: card));
    if (id == RushState.you && _userPlays) {
      _put(_s.copyWith(phase: RushPhase.event));
      await _continue();
      if (!ref.mounted) return;
    }
    switch (card) {
      case RushEventCard.extraCredit:
        final difficulty = _fallback(RushDifficulty.hard);
        final round = _draw(difficulty, _s.match.player(id).position);
        final right = await _answerOf(
          id,
          RushAsk(
            round: round,
            kind: RushAskKind.extraCredit,
            difficulty: difficulty,
          ),
        );
        if (right != null) {
          _update((m) => m.extraCredit(id, right: right));
        }
      case RushEventCard.freePeriod:
        final roll = 1 + _random.nextInt(RushDifficulty.medium.dieSides);
        final from = _s.match.active.position;
        _update((m) {
          final moved = m.move(roll);
          return moved.note(
            RushNote(
              RushNoteKind.moved,
              id,
              amount: roll,
              at: moved.active.position,
            ),
          );
        });
        await _walk(from, RushBoard.path(from, roll), RushWalkKind.freePeriod);
        if (!ref.mounted) return;
        await _space();
      case RushEventCard.libraryHours ||
          RushEventCard.lostNotes ||
          RushEventCard.fireDrill ||
          RushEventCard.scholarship:
        break;
    }
  }

  Future<void> _canteen() async {
    final id = _s.match.active.id;
    if (id == RushState.you && _userPlays) {
      _step(_s.copyWith(phase: RushPhase.shopping), RushRules.canteenSeconds);
      await _wait<void>();
      return;
    }
    if (!_asPerson(id)) {
      _update((m) => RushBots.shop(m, id));
      return;
    }
    final match = _s.match;
    _put(
      _s.copyWith(
        phase: RushPhase.waiting,
        waiting: RushWait(RushWaitKind.shopping, [
          id,
        ], RushRules.canteenSeconds),
      ),
    );
    final reply = await _request(
      RushRequest(
        playerId: id,
        kind: RushRequestKind.shop,
        round: match.round,
        limit: const Duration(seconds: RushRules.canteenSeconds),
        options: [
          if (match.canBuyCredit(id)) RushBots.credit,
          for (final item in RushItem.values)
            if (match.canBuy(id, item)) item.name,
        ],
        suggested: RushReply(buys: RushBots.shoppingList(match, id)),
      ),
    );
    if (!ref.mounted) return;
    _put(_s.copyWith(waiting: null));
    if (reply != null) {
      _update((m) => RushBots.applyBuys(m, id, reply.buys));
    }
  }

  // ── Questions ──────────────────────────────────────────────────────────

  /// [id] alone answers [ask] (Exam Hall, Shortcut, Extra credit). Null
  /// when the match went away meanwhile.
  Future<bool?> _answerOf(String id, RushAsk ask) async {
    final answered = await _answers(ask, [id]);
    if (answered == null) return null;
    final (results, userAnswered) = answered;
    final right = results[id]!.$1;
    _update((m) => m.answer(id, right: right));
    if (userAnswered) {
      await _continue();
      if (!ref.mounted) return null;
    }
    return right;
  }

  /// [ids] answer [ask]'s question at the same time: computers (and people
  /// a computer plays for) at once, people through requests, the user on
  /// screen. [difficultyOf] makes it easier for someone (Notes). Returns
  /// everyone's result and time (no answer in time is wrong at the limit)
  /// and whether the user answered on screen; then the question stays
  /// revealed until the caller goes on ([_continue]). Null when the match
  /// went away meanwhile.
  Future<(Map<String, (bool, Duration)>, bool)?> _answers(
    RushAsk ask,
    List<String> ids, {
    Map<String, RushDifficulty> difficultyOf = const {},
  }) async {
    final results = <String, (bool, Duration)>{};
    final asking = <String, Future<(bool, Duration)>>{};
    var userAsked = false;
    for (final id in ids) {
      final difficulty = difficultyOf[id] ?? ask.difficulty;
      if (id == RushState.you && _userPlays) {
        userAsked = true;
      } else if (_asPerson(id)) {
        asking[id] = _requestAnswer(id, ask, difficulty);
      } else {
        results[id] = _classmate(
          _s.match.player(id),
          difficulty,
          seconds: ask.timeLimit,
        );
      }
    }
    if (userAsked) {
      final serial = _asked + 1;
      for (final MapEntry(key: id, value: answer) in asking.entries) {
        unawaited(
          answer.then((result) {
            final now = state.value;
            if (!ref.mounted || now == null || _asked != serial) return;
            _put(now.copyWith(others: {...now.others, id: result.$1}));
          }),
        );
      }
      final mine = await _ask(
        ask,
        others: {
          for (final MapEntry(:key, :value) in results.entries)
            if (key != RushState.you) key: value.$1,
          for (final id in asking.keys) id: null,
        },
      );
      if (!ref.mounted) return null;
      results[RushState.you] = mine;
    } else if (asking.isNotEmpty) {
      _put(
        _s.copyWith(
          phase: RushPhase.waiting,
          waiting: RushWait(RushWaitKind.answering, [
            ...asking.keys,
          ], ask.timeLimit),
        ),
      );
    }
    for (final MapEntry(key: id, value: answer) in asking.entries) {
      results[id] = await answer;
      if (!ref.mounted) return null;
    }
    if (asking.isNotEmpty && !userAsked) _put(_s.copyWith(waiting: null));
    return (results, userAsked);
  }

  /// A person's answer to [ask]: right or not, and their time; wrong at
  /// the limit with no reply.
  Future<(bool, Duration)> _requestAnswer(
    String id,
    RushAsk ask,
    RushDifficulty difficulty,
  ) async {
    final round = ask.round;
    final limit = Duration(seconds: ask.timeLimit);
    final reply = await _request(
      RushRequest(
        playerId: id,
        kind: RushRequestKind.answer,
        round: _s.match.round,
        limit: limit,
        options: round.options,
        difficulty: difficulty.name,
        typed: round.isTyped,
        correctOption: round.isTyped ? null : round.correctIndex,
        rightText: round.isTyped ? round.answer : null,
      ),
    );
    if (reply == null) return (false, limit);
    final right = round.isTyped
        ? round.accepts(reply.text ?? '')
        : reply.option == round.correctIndex;
    return (right, reply.took);
  }

  /// Puts [ask] on screen and waits for the user's answer; then the phase
  /// is [RushPhase.revealed], with [others]' results (null while someone
  /// is still answering). Returns whether the user was right and how long
  /// they took.
  Future<(bool, Duration)> _ask(
    RushAsk ask, {
    Map<String, bool?> others = const {},
  }) async {
    _asked++;
    _put(
      _s.copyWith(
        phase: RushPhase.answering,
        ask: ask,
        picked: null,
        typed: '',
        right: null,
        timedOut: false,
        secondsLeft: ask.timeLimit,
        others: others,
        stepSecondsLeft: null,
      ),
    );
    final right = await _wait<bool>();
    final now = _s;
    if (!right) {
      final round = now.ask!.round;
      final given = now.timedOut
          ? null
          : givenOf(round, picked: now.picked, typed: now.typed);
      _put(
        now.copyWith(
          missed: [
            ...now.missed,
            MissedRound(round, given: given),
          ],
        ),
      );
    }
    final used = ask.timeLimit - (now.secondsLeft ?? 0);
    return (right, Duration(seconds: used));
  }

  /// A computer's answer (right, time) at [difficulty]; a person who is
  /// away or gone answers like a [RushRules.standInLevel] computer.
  (bool, Duration) _classmate(
    RushPlayer p,
    RushDifficulty difficulty, {
    int? seconds,
  }) => RushBots.answer(
    p.level ?? RushRules.standInLevel,
    difficulty,
    _random,
    seconds: seconds,
  );

  /// [difficulty] if the quiz has questions for it, else the nearest one
  /// it has.
  RushDifficulty _fallback(RushDifficulty difficulty) {
    final allowed = _s.difficulties;
    if (allowed.contains(difficulty)) return difficulty;
    final order = [...RushDifficulty.values]
      ..sort(
        (a, b) => (a.index - difficulty.index).abs().compareTo(
          (b.index - difficulty.index).abs(),
        ),
      );
    return order.firstWhere(allowed.contains);
  }

  BossFightRound _draw(RushDifficulty difficulty, int position) =>
      _deck.draw(_fallback(difficulty), zone: _s.match.board.zoneAt(position))!;

  List<int> _rolls(RushDifficulty difficulty) {
    final two = _s.match.turnItem == RushItem.extraDie;
    return [
      for (var i = 0; i < (two ? 2 : 1); i++)
        1 + _random.nextInt(difficulty.dieSides),
    ];
  }

  /// The rival or partner [id] picks: the user on screen (the computer's
  /// pick when the clock runs out), a person by reply (the computer's pick
  /// with none), a computer at once. Null when the match went away.
  Future<String?> _pickFor(String id, RushPick pick) async {
    final match = _s.match;
    final computers = pick == RushPick.duel
        ? RushBots.duelRival(match, id)
        : RushBots.groupPartner(match, id);
    if (id == RushState.you && _userPlays) {
      _step(
        _s.copyWith(phase: RushPhase.picking, pick: pick),
        RushRules.pickSeconds,
      );
      final picked = await _wait<String?>();
      if (!ref.mounted) return null;
      _put(_s.copyWith(pick: null));
      return picked ?? computers;
    }
    if (!_asPerson(id)) return computers;
    _put(
      _s.copyWith(
        phase: RushPhase.waiting,
        waiting: RushWait(RushWaitKind.picking, [id], RushRules.pickSeconds),
      ),
    );
    final rivals = [for (final p in match.rivalsOf(id)) p.id];
    final reply = await _request(
      RushRequest(
        playerId: id,
        kind: RushRequestKind.pick,
        round: match.round,
        limit: const Duration(seconds: RushRules.pickSeconds),
        options: rivals,
        suggested: RushReply(choice: computers),
      ),
    );
    if (!ref.mounted) return null;
    _put(_s.copyWith(waiting: null));
    final choice = reply?.choice;
    return choice != null && rivals.contains(choice) ? choice : computers;
  }

  Future<void> _finish() async {
    _put(
      _s.copyWith(
        phase: RushPhase.finished,
        waiting: null,
        stepSecondsLeft: null,
      ),
    );
    final done = _s;
    unawaited(
      bankMisses(ref, _quizId, done.missed.map((m) => m.round.question)),
    );
    final rooms = _rooms;
    if (rooms != null) {
      unawaited(
        rooms.finish(setup.roomCode!).then<void>((_) {}, onError: (_) {}),
      );
    }
    try {
      await ref
          .read(walletRepositoryProvider)
          .earn(studyPoints: done.studyPoints, xp: done.xp);
      if (ref.mounted) ref.invalidate(walletProvider);
    } on RepositoryException {
      if (!ref.mounted || state.value?.phase != RushPhase.finished) return;
      _put(_s.copyWith(rewardFailed: true));
    }
  }

  // ── The user's calls ───────────────────────────────────────────────────

  /// On the user's turn, before choosing: uses [item] (Extra die, Trap, or
  /// a Swap with [target]).
  void useItem(RushItem item, {String? target}) {
    final now = state.value;
    if (now == null || now.phase != RushPhase.choosing) return;
    if (item == RushItem.notes || !now.match.canUse(item)) return;
    if (item == RushItem.swap && (target == null || target == RushState.you)) {
      return;
    }
    _put(now.copyWith(match: now.match.use(item, target: target)));
  }

  /// On the user's turn: the difficulty of their question.
  void choose(RushDifficulty difficulty) {
    final now = state.value;
    if (now == null || !now.difficulties.contains(difficulty)) return;
    _resume({RushPhase.choosing}, difficulty);
  }

  /// On the user's own question: Notes make it one step easier.
  void useNotes() {
    final now = state.value;
    if (now == null || !now.canUseNotes) return;
    final ask = now.ask!;
    _put(
      now.copyWith(
        match: now.match.use(RushItem.notes),
        ask: ask.withRound(ask.round.withHint(_random)),
      ),
    );
  }

  /// Picks [option] on a true or false or multiple choice question.
  void answer(int option) {
    final now = state.value;
    if (now == null || now.phase != RushPhase.answering) return;
    final round = now.ask!.round;
    if (round.isTyped) return;
    if (option < 0 || option >= round.options.length) return;
    if (round.removed.contains(option)) return;
    _reveal(now.copyWith(picked: option), option == round.correctIndex);
  }

  /// The text of a typed answer.
  void type(String text) {
    final now = state.value;
    if (now == null || now.phase != RushPhase.answering) return;
    if (!now.ask!.round.isTyped) return;
    _put(now.copyWith(typed: text));
  }

  /// Sends a typed answer.
  void submit() {
    final now = state.value;
    if (now == null || !now.canSubmit) return;
    _reveal(now, now.ask!.round.accepts(now.typed));
  }

  /// One second: of the question's timer (at zero it is missed), of the
  /// people the match waits for, or of the user's step (at zero the match
  /// does the default and goes on).
  void tick() {
    final now = state.value;
    if (now == null) return;
    switch (now.phase) {
      case RushPhase.answering:
        final left = now.secondsLeft;
        if (left == null) return;
        if (left > 1) {
          _put(now.copyWith(secondsLeft: left - 1));
        } else {
          _reveal(now.copyWith(secondsLeft: 0, timedOut: true), false);
        }
      case RushPhase.revealed when !now.allIn:
        final left = now.secondsLeft;
        if (left != null && left > 0) {
          _put(now.copyWith(secondsLeft: left - 1));
        }
      case RushPhase.waiting:
        final waiting = now.waiting;
        if (waiting != null) _put(now.copyWith(waiting: waiting.tick()));
      case RushPhase.choosing ||
          RushPhase.picking ||
          RushPhase.shopping ||
          RushPhase.revealed ||
          RushPhase.event ||
          RushPhase.summary:
        final left = now.stepSecondsLeft;
        if (left == null) return;
        if (left > 1) {
          _put(now.copyWith(stepSecondsLeft: left - 1));
        } else {
          _resume({now.phase});
        }
      case RushPhase.starting ||
          RushPhase.moving ||
          RushPhase.finished ||
          RushPhase.unplayable:
        return;
    }
  }

  void _reveal(RushState answered, bool right) {
    _put(answered.copyWith(phase: RushPhase.revealed, right: right));
    final waiting = _waiting;
    if (waiting == null || waiting.isCompleted) return;
    _waiting = null;
    waiting.complete(right);
  }

  /// Goes on after an answer (once everyone has answered), an event card
  /// or a turn's summary.
  void next() {
    final now = state.value;
    if (now == null || (now.phase == RushPhase.revealed && !now.allIn)) {
      return;
    }
    _resume({RushPhase.revealed, RushPhase.event, RushPhase.summary});
  }

  /// Picks the rival (Duel) or partner (Group Study).
  void pickPlayer(String id) {
    final now = state.value;
    if (now == null || id == RushState.you) return;
    if (!now.match.players.any((p) => p.id == id)) return;
    _resume({RushPhase.picking}, id);
  }

  /// At the Canteen: buys [item].
  void buy(RushItem item) {
    final now = state.value;
    if (now == null || now.phase != RushPhase.shopping) return;
    if (!now.match.canBuy(RushState.you, item)) return;
    _put(now.copyWith(match: now.match.buy(RushState.you, item)));
  }

  /// At the Canteen: buys a Credit.
  void buyCredit() {
    final now = state.value;
    if (now == null || now.phase != RushPhase.shopping) return;
    if (!now.match.canBuyCredit(RushState.you)) return;
    _put(now.copyWith(match: now.match.buyCredit(RushState.you)));
  }

  void leaveCanteen() => _resume({RushPhase.shopping});

  /// Online: the user is back after being away; they play from their next
  /// step.
  void imBack() {
    final now = state.value;
    if (now == null || !_away.remove(RushState.you)) return;
    _missedTurns[RushState.you] = 0;
    _put(now.copyWith(away: {..._away}));
    final seatId = _myId;
    if (seatId != null) unawaited(_setAway(seatId, away: false));
  }

  /// Online: the user leaves the room in the middle of the match; the
  /// others play on with a computer in their seat, and the user gets no
  /// rewards.
  Future<void> leave() async {
    final code = setup.roomCode;
    final rooms = _rooms;
    if (code == null || rooms == null) return;
    try {
      await rooms.leave(code);
    } on RepositoryException {
      // They are leaving anyway.
    }
  }

  /// A new match with the same setup.
  void restart() => ref.invalidateSelf();

  /// Online, after the match: the room opens again with the same people
  /// (the page then goes back to it); false when it could not, as when the
  /// room closed. Offline: a new match here ([restart]).
  Future<bool> playAgain() async {
    final code = setup.roomCode;
    final rooms = _rooms;
    if (code == null || rooms == null) {
      restart();
      return true;
    }
    try {
      await rooms.playAgain(code);
      return true;
    } on RepositoryException {
      return false;
    }
  }
}

final semesterRushControllerProvider = AsyncNotifierProvider.autoDispose
    .family<SemesterRushController, RushState, RushSetup>(
      SemesterRushController.new,
    );

/// The dice of a match: the turn order, the rolls, the questions and the
/// classmates' answers. Tests seed it.
final semesterRushRandomProvider = Provider<Random>((_) => Random());

/// Whether question timers tick by themselves. Tests and renders turn it
/// off and call [SemesterRushController.tick] themselves.
final semesterRushClockProvider = Provider<bool>((_) => true);

/// How long walks and turn starts stay on screen; off with the clock.
final semesterRushPaceProvider = Provider<RushPace>(
  (ref) =>
      ref.watch(semesterRushClockProvider) ? const RushPace() : RushPace.off,
);
