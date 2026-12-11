import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../profile/application/profile_providers.dart';
import 'boss_fight_round.dart';
import 'semester_rush_board.dart';
import 'semester_rush_bots.dart';
import 'semester_rush_deck.dart';
import 'semester_rush_match.dart';
import 'semester_rush_rules.dart';

/// How a Semester Rush match is set up (D-34): the quiz, the length and a
/// level for each computer classmate (1 to 5, until real players can join).
final class RushSetup {
  const RushSetup({
    required this.quizId,
    this.length = RushLength.quick,
    this.classmates = defaultClassmates,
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

  /// A setup from a route's query (`length=full&classmates=senior,freshman`);
  /// unknown or missing values fall back to the defaults.
  factory RushSetup.fromQuery(String quizId, Map<String, String> query) {
    final length = RushLength.values.where((l) => l.name == query[lengthKey]);
    final levels = [
      for (final name in (query[classmatesKey] ?? '').split(','))
        ...RushLevel.values.where((l) => l.name == name),
    ];
    const max = RushRules.maxPlayers - 1;
    return RushSetup(
      quizId: quizId,
      length: length.isEmpty ? RushLength.quick : length.first,
      classmates: levels.isEmpty
          ? defaultClassmates
          : levels.take(max).toList(),
    );
  }

  static const lengthKey = 'length';
  static const classmatesKey = 'classmates';

  Map<String, String> toQuery() => {
    lengthKey: length.name,
    classmatesKey: [for (final l in classmates) l.name].join(','),
  };

  @override
  bool operator ==(Object other) =>
      other is RushSetup &&
      other.quizId == quizId &&
      other.length == length &&
      other.classmates.length == classmates.length &&
      [
        for (var i = 0; i < classmates.length; i++)
          other.classmates[i] == classmates[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(quizId, length, Object.hashAll(classmates));
}

/// Where the match waits for the user.
enum RushPhase {
  /// The user's turn: use an item, then choose a difficulty.
  choosing,

  /// A question is on screen for the user ([RushState.ask]).
  answering,

  /// The question's answer is shown, with everyone's results.
  revealed,

  /// The user picks a rival or partner ([RushState.pick]).
  picking,

  /// An event card is shown ([RushState.card]).
  event,

  /// The Canteen is open to the user.
  shopping,

  /// What the turn did ([RushMatch.log] since [RushState.turnStart]).
  summary,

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

  /// The other players' results on the same question: id → right.
  final Map<String, bool> others;
  final RushPick? pick;
  final RushEventCard? card;

  /// Where this turn's notes start in [RushMatch.log].
  final int turnStart;

  /// Questions the user missed, for the review at the end.
  final List<BossFightRound> missed;
  final bool rewardFailed;

  RushPlayer get me => match.player(you);
  bool get isYourTurn => match.active.id == you;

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
    Map<String, bool>? others,
    Object? pick = _keep,
    Object? card = _keep,
    int? turnStart,
    List<BossFightRound>? missed,
    bool? rewardFailed,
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
  );

  static const _keep = Object();
}

/// Plays a Semester Rush match against computer classmates (D-34).
///
/// The match runs as one loop of turns written in order ([_run]); where it
/// needs the user it sets a [RushPhase] and waits for the matching call:
/// [useItem] and [choose] on their turn, [answer] (or [type] and [submit],
/// and [tick] each second) on a question, [next] after an answer, an event
/// card or a turn's summary, [pickPlayer] for a Duel or Group Study, and
/// [buy], [buyCredit] and [leaveCanteen] at the Canteen. Classmates play
/// at once. At the end the user's XP and study points are added once.
class SemesterRushController extends AsyncNotifier<RushState> {
  SemesterRushController(this.setup);

  final RushSetup setup;

  late Random _random;
  late RushDeck _deck;
  Completer<Object?>? _waiting;

  /// Which build the loop belongs to, and the last build whose loop has
  /// started: a restart begins a new match only once its own state is in.
  int _build = 0;
  int _started = 0;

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
    _waiting = null;
    final questions = await ref
        .watch(quizRepositoryProvider)
        .fetchQuestions(setup.quizId);
    _deck = RushDeck(questions, _random);
    final players = [
      const RushPlayer(id: RushState.you, name: 'You'),
      for (var i = 0; i < setup.classmates.length; i++)
        RushPlayer(
          id: 'classmate-$i',
          name: RushBots.names[i % RushBots.names.length],
          level: setup.classmates[i],
        ),
    ];
    final match = RushMatch.start(
      players: players,
      length: setup.length,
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
    waiting.complete(value);
    return true;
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
        ),
      );
      if (_s.isYourTurn) {
        await _yourTurn();
      } else {
        await _classmateTurn();
      }
      if (!ref.mounted) return;
      _put(_s.copyWith(phase: RushPhase.summary));
      await _wait<void>();
      if (!ref.mounted) return;
      _update((m) => m.nextTurn(_random));
    }
  }

  Future<void> _yourTurn() async {
    _put(_s.copyWith(phase: RushPhase.choosing));
    final difficulty = await _wait<RushDifficulty>();
    if (!ref.mounted) return;
    final rolls = _rolls(difficulty);
    final match = _s.match;
    final round = _draw(difficulty, match.active.position);
    final others = {
      for (final p in match.rivalsOf(RushState.you))
        p.id: _classmate(p, difficulty).$1,
    };
    _put(_s.copyWith(difficulty: difficulty, rolls: rolls));
    final (right, _) = await _ask(
      RushAsk(round: round, kind: RushAskKind.turn, difficulty: difficulty),
      others: others,
    );
    if (!ref.mounted) return;
    _update((m) {
      var next = m
          .answer(RushState.you, right: right)
          .earnMerits(RushState.you, right ? difficulty.merits : 0);
      for (final MapEntry(:key, :value) in others.entries) {
        next = next
            .answer(key, right: value)
            .earnMerits(key, value ? RushRules.studyAlongMerits : 0);
      }
      return next;
    });
    await _wait<void>();
    if (!ref.mounted) return;
    await _moveAndPlay(right ? _s.rollTotal : 1, right: right);
  }

  Future<void> _classmateTurn() async {
    var match = _s.match;
    final bot = match.active;
    final use = RushBots.item(match);
    if (use != null) match = match.use(use.$1, target: use.$2);
    final difficulty = _fallback(
      RushBots.difficulty(match, bot.id, _s.difficulties),
    );
    var asked = difficulty;
    if (RushBots.usesNotes(match, difficulty)) {
      match = match.use(RushItem.notes);
      asked = RushDifficulty.values[difficulty.index - 1];
    }
    _put(
      _s.copyWith(
        match: match,
        difficulty: difficulty,
        rolls: _rolls(
          difficulty,
          extraDie: match.turnItem == RushItem.extraDie,
        ),
      ),
    );
    final round = _draw(difficulty, match.active.position);
    final botRight = _classmate(bot, asked).$1;
    final others = {
      bot.id: botRight,
      for (final p in match.rivalsOf(bot.id))
        if (p.id != RushState.you) p.id: _classmate(p, difficulty).$1,
    };
    final (right, _) = await _ask(
      RushAsk(
        round: round,
        kind: RushAskKind.along,
        difficulty: difficulty,
        otherId: bot.id,
      ),
      others: others,
    );
    if (!ref.mounted) return;
    _update((m) {
      var next = m
          .answer(bot.id, right: botRight)
          .earnMerits(bot.id, botRight ? difficulty.merits : 0)
          .answer(RushState.you, right: right)
          .earnMerits(RushState.you, right ? RushRules.studyAlongMerits : 0);
      for (final MapEntry(:key, :value) in others.entries) {
        if (key == bot.id) continue;
        next = next
            .answer(key, right: value)
            .earnMerits(key, value ? RushRules.studyAlongMerits : 0);
      }
      return next;
    });
    await _wait<void>();
    if (!ref.mounted) return;
    await _moveAndPlay(botRight ? _s.rollTotal : 1, right: botRight);
  }

  /// The active player moves [steps], plays the space they stop on, then
  /// the Canteen if they passed it.
  Future<void> _moveAndPlay(int steps, {required bool right}) async {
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
    await _space();
    if (!ref.mounted || !_s.match.passedCanteen) return;
    await _canteen();
  }

  // ── Spaces ─────────────────────────────────────────────────────────────

  Future<void> _space() async {
    final match = _s.match;
    final id = match.active.id;
    final mine = id == RushState.you;
    switch (RushBoard.spaceAt(match.active.position)) {
      case RushSpace.examHall:
        await _examHall(id);
      case RushSpace.duel:
        final rival = mine
            ? await _pick(RushPick.duel)
            : RushBots.duelRival(match, id);
        if (rival != null) await _duel(id, rival);
      case RushSpace.popQuiz:
        await _popQuiz();
      case RushSpace.groupStudy:
        final partner = mine
            ? await _pick(RushPick.groupStudy)
            : RushBots.groupPartner(match, id);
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
      final results = <String, (bool, Duration)>{};
      for (final id in [a, b]) {
        if (id != RushState.you) {
          results[id] = _classmate(_s.match.player(id), difficulty);
        }
      }
      if (results.length < 2) {
        final rival = a == RushState.you ? b : a;
        final answer = await _ask(
          RushAsk(
            round: round,
            kind: RushAskKind.duel,
            difficulty: difficulty,
            index: i,
            count: RushRules.duelQuestions,
            otherId: rival,
          ),
          others: {rival: results[rival]!.$1},
        );
        if (!ref.mounted) return;
        results[RushState.you] = answer;
      }
      _update((m) {
        var next = m;
        for (final MapEntry(:key, :value) in results.entries) {
          next = next.answer(key, right: value.$1);
        }
        return next;
      });
      if (results.containsKey(RushState.you) &&
          (a == RushState.you || b == RushState.you)) {
        await _wait<void>();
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
    final results = {
      for (final p in _s.match.players)
        if (p.id != RushState.you)
          p.id: _classmate(p, difficulty, seconds: RushRules.popQuizSeconds),
    };
    final mine = await _ask(
      RushAsk(
        round: round,
        kind: RushAskKind.popQuiz,
        difficulty: difficulty,
        seconds: RushRules.popQuizSeconds,
      ),
      others: {
        for (final MapEntry(:key, :value) in results.entries) key: value.$1,
      },
    );
    if (!ref.mounted) return;
    results[RushState.you] = mine;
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
    await _wait<void>();
  }

  Future<void> _groupStudy(String a, String b) async {
    final difficulty = _fallback(RushDifficulty.medium);
    final round = _draw(difficulty, _s.match.player(a).position);
    final results = <String, bool>{};
    for (final id in [a, b]) {
      if (id != RushState.you) {
        results[id] = _classmate(_s.match.player(id), difficulty).$1;
      }
    }
    if (results.length < 2) {
      final partner = a == RushState.you ? b : a;
      final (right, _) = await _ask(
        RushAsk(
          round: round,
          kind: RushAskKind.groupStudy,
          difficulty: difficulty,
          otherId: partner,
        ),
        others: {partner: results[partner]!},
      );
      if (!ref.mounted) return;
      results[RushState.you] = right;
    }
    _update((m) {
      var next = m;
      for (final MapEntry(:key, :value) in results.entries) {
        next = next.answer(key, right: value);
      }
      return next.groupStudy(a, b, aRight: results[a]!, bRight: results[b]!);
    });
    if (a == RushState.you || b == RushState.you) await _wait<void>();
  }

  Future<void> _shortcut(String id) async {
    final difficulty = _fallback(RushDifficulty.hard);
    final round = _draw(difficulty, _s.match.player(id).position);
    final right = await _answerOf(
      id,
      RushAsk(round: round, kind: RushAskKind.shortcut, difficulty: difficulty),
    );
    if (right != true) return;
    _update((m) => m.jump(RushBoard.nextExamHall(m.active.position)));
    await _examHall(id);
  }

  Future<void> _event(String id) async {
    final (match, card) = _s.match.drawEvent(_random);
    _put(_s.copyWith(match: match, card: card));
    if (id == RushState.you) {
      _put(_s.copyWith(phase: RushPhase.event));
      await _wait<void>();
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
    if (id != RushState.you) {
      _update((m) => RushBots.shop(m, id));
      return;
    }
    _put(_s.copyWith(phase: RushPhase.shopping));
    await _wait<void>();
  }

  // ── Questions ──────────────────────────────────────────────────────────

  /// [id] answers [ask]: the user on screen (with the answer shown after),
  /// a classmate at once. Null when the match went away meanwhile.
  Future<bool?> _answerOf(String id, RushAsk ask) async {
    if (id != RushState.you) {
      final right = _classmate(
        _s.match.player(id),
        ask.difficulty,
        seconds: ask.timeLimit,
      ).$1;
      _update((m) => m.answer(id, right: right));
      return right;
    }
    final (right, _) = await _ask(ask);
    if (!ref.mounted) return null;
    _update((m) => m.answer(id, right: right));
    await _wait<void>();
    if (!ref.mounted) return null;
    return right;
  }

  /// Puts [ask] on screen and waits for the user's answer; then the phase
  /// is [RushPhase.revealed], with [others]' results. Returns whether the
  /// user was right and how long they took.
  Future<(bool, Duration)> _ask(
    RushAsk ask, {
    Map<String, bool> others = const {},
  }) async {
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
      ),
    );
    final right = await _wait<bool>();
    final now = _s;
    if (!right) {
      _put(now.copyWith(missed: [...now.missed, now.ask!.round]));
    }
    final used = ask.timeLimit - (now.secondsLeft ?? 0);
    return (right, Duration(seconds: used));
  }

  /// A classmate's answer (right, time) at [difficulty].
  (bool, Duration) _classmate(
    RushPlayer p,
    RushDifficulty difficulty, {
    int? seconds,
  }) => RushBots.answer(
    p.level ?? RushLevel.sophomore,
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

  List<int> _rolls(RushDifficulty difficulty, {bool? extraDie}) {
    final two = extraDie ?? _s.match.turnItem == RushItem.extraDie;
    return [
      for (var i = 0; i < (two ? 2 : 1); i++)
        1 + _random.nextInt(difficulty.dieSides),
    ];
  }

  Future<String?> _pick(RushPick pick) async {
    _put(_s.copyWith(phase: RushPhase.picking, pick: pick));
    final id = await _wait<String>();
    if (!ref.mounted) return null;
    _put(_s.copyWith(pick: null));
    return id;
  }

  Future<void> _finish() async {
    _put(_s.copyWith(phase: RushPhase.finished));
    final done = _s;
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

  /// One second of the question's timer; at zero it is missed.
  void tick() {
    final now = state.value;
    final left = now?.secondsLeft;
    if (now == null || now.phase != RushPhase.answering || left == null) {
      return;
    }
    if (left > 1) {
      _put(now.copyWith(secondsLeft: left - 1));
    } else {
      _reveal(now.copyWith(secondsLeft: 0, timedOut: true), false);
    }
  }

  void _reveal(RushState answered, bool right) {
    _put(answered.copyWith(phase: RushPhase.revealed, right: right));
    final waiting = _waiting;
    if (waiting == null || waiting.isCompleted) return;
    _waiting = null;
    waiting.complete(right);
  }

  /// Goes on after an answer, an event card or a turn's summary.
  void next() =>
      _resume({RushPhase.revealed, RushPhase.event, RushPhase.summary});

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

  /// A new match with the same setup.
  void restart() => ref.invalidateSelf();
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
