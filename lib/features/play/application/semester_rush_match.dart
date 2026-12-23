import 'dart:math';

import 'semester_rush_board.dart';
import 'semester_rush_rules.dart';

/// A player in a Semester Rush match (D-34): the user, or a computer
/// classmate with a [level] until real players can join.
final class RushPlayer {
  const RushPlayer({
    required this.id,
    required this.name,
    this.level,
    this.position = RushBoard.enrollmentIndex,
    this.credits = 0,
    this.merits = RushRules.startMerits,
    this.items = const [],
    this.rights = 0,
    this.answered = 0,
    this.duelsWon = 0,
    this.groupCredits = 0,
    this.halfwayRank,
  });

  final String id;
  final String name;

  /// How a computer classmate answers; null for a person.
  final RushLevel? level;

  /// The space the player is on.
  final int position;

  /// What wins the match.
  final int credits;

  /// The match's own money; it ends with the match.
  final int merits;

  /// Items carried, at most [RushRules.itemSlots].
  final List<RushItem> items;

  /// Questions answered right, and answered at all, in the whole match.
  final int rights;
  final int answered;

  /// For the awards: Duels won, and Credits from Group Study.
  final int duelsWon;
  final int groupCredits;

  /// The player's place when half the rounds were played (Comeback Kid).
  final int? halfwayRank;

  bool get isBot => level != null;

  bool get hasFreeSlot => items.length < RushRules.itemSlots;

  RushPlayer copyWith({
    int? position,
    int? credits,
    int? merits,
    List<RushItem>? items,
    int? rights,
    int? answered,
    int? duelsWon,
    int? groupCredits,
    int? halfwayRank,
  }) => RushPlayer(
    id: id,
    name: name,
    level: level,
    position: position ?? this.position,
    credits: credits ?? this.credits,
    merits: merits ?? this.merits,
    items: items ?? this.items,
    rights: rights ?? this.rights,
    answered: answered ?? this.answered,
    duelsWon: duelsWon ?? this.duelsWon,
    groupCredits: groupCredits ?? this.groupCredits,
    halfwayRank: halfwayRank ?? this.halfwayRank,
  );
}

/// Something the match did by itself, for the board to announce: an
/// allowance on passing Enrollment, a Trap, a Shield, last place's free
/// item, and so on.
enum RushNoteKind {
  /// The active player's turn question and move: [RushNote.right],
  /// [RushNote.amount] spaces, to [RushNote.at].
  moved,
  allowance,
  trapSet,
  trapSprung,
  shieldUsed,
  bought,
  boughtCredit,
  itemUsed,
  swapped,
  help,
  duelWon,
  duelDraw,
  examHall,
  groupStudy,
  popQuiz,
  event,
  scholarship,
  lostMerits,
  finalsWeek,
}

final class RushNote {
  const RushNote(
    this.kind,
    this.playerId, {
    this.otherId,
    this.amount = 0,
    this.item,
    this.card,
    this.at,
    this.right,
  });

  final RushNoteKind kind;
  final String playerId;

  /// The rival or partner, when there is one.
  final String? otherId;

  /// Merits or Credits, as the kind says.
  final int amount;
  final RushItem? item;
  final RushEventCard? card;

  /// The space a move ended on.
  final int? at;

  /// Whether the question of a move was answered right.
  final bool? right;
}

/// The awards at the end of a match; titles only, no reward.
enum RushAward {
  topOfTheClass('Top of the Class', 'Most right answers'),
  duelChampion('Duel Champion', 'Most Duels won'),
  studyBuddy('Best Study Buddy', 'Most Credits from Group Study'),
  comebackKid('Comeback Kid', 'Climbed the most since halfway');

  const RushAward(this.label, this.description);

  final String label;
  final String description;
}

/// A Semester Rush match on the board (D-34): who is where with what,
/// whose turn it is, and the [log] of what the match did by itself.
///
/// Every change returns a new match. The questions, the dice and the
/// players' choices come from outside (the controller); this class keeps
/// the score by the rules in [RushRules].
final class RushMatch {
  const RushMatch({
    required this.players,
    required this.length,
    required this.board,
    this.round = 1,
    this.turn = 0,
    this.traps = const {},
    this.events = const [],
    this.log = const [],
    this.itemsUsed = 0,
    this.turnItem,
    this.boughtCredits = 0,
    this.passedCanteen = false,
    this.finished = false,
  });

  /// A new match: [players] in a shuffled turn order, everyone on
  /// Enrollment with the starting Merits, and a shuffled event deck.
  factory RushMatch.start({
    required List<RushPlayer> players,
    required RushLength length,
    required Random random,
    List<String> categories = const [],
  }) {
    if (players.length < RushRules.minPlayers ||
        players.length > RushRules.maxPlayers) {
      throw ArgumentError.value(players.length, 'players');
    }
    return RushMatch(
      players: [...players]..shuffle(random),
      length: length,
      board: RushBoard(categories: categories),
      events: [...RushEventCard.values]..shuffle(random),
    );
  }

  /// In turn order.
  final List<RushPlayer> players;
  final RushLength length;
  final RushBoard board;

  /// From 1 to [RushLength.rounds].
  final int round;

  /// Whose turn it is: an index into [players].
  final int turn;

  /// Traps on the board: space → the player who set it.
  final Map<int, String> traps;

  /// The event cards still to draw, in order; a fresh shuffle when empty.
  final List<RushEventCard> events;

  /// What the match did by itself, oldest first.
  final List<RushNote> log;

  /// Items the active player used this turn, and the one in play (Notes,
  /// Extra die).
  final int itemsUsed;
  final RushItem? turnItem;

  /// Credits the active player bought at the Canteen this turn.
  final int boughtCredits;

  /// The active player passed or stopped on the Canteen this turn: the
  /// Canteen opens once the space is done.
  final bool passedCanteen;
  final bool finished;

  RushPlayer get active => players[turn];

  RushPlayer player(String id) => players.firstWhere((p) => p.id == id);

  bool get isFinals => length.isFinals(round);

  /// Rivals of [id], in turn order.
  List<RushPlayer> rivalsOf(String id) => [
    for (final p in players)
      if (p.id != id) p,
  ];

  RushMatch copyWith({
    List<RushPlayer>? players,
    int? round,
    int? turn,
    Map<int, String>? traps,
    List<RushEventCard>? events,
    List<RushNote>? log,
    int? itemsUsed,
    Object? turnItem = _keep,
    int? boughtCredits,
    bool? passedCanteen,
    bool? finished,
  }) => RushMatch(
    players: players ?? this.players,
    length: length,
    board: board,
    round: round ?? this.round,
    turn: turn ?? this.turn,
    traps: traps ?? this.traps,
    events: events ?? this.events,
    log: log ?? this.log,
    itemsUsed: itemsUsed ?? this.itemsUsed,
    turnItem: identical(turnItem, _keep)
        ? this.turnItem
        : turnItem as RushItem?,
    boughtCredits: boughtCredits ?? this.boughtCredits,
    passedCanteen: passedCanteen ?? this.passedCanteen,
    finished: finished ?? this.finished,
  );

  static const _keep = Object();

  RushMatch _with(String id, RushPlayer Function(RushPlayer p) change) =>
      copyWith(players: [for (final p in players) p.id == id ? change(p) : p]);

  RushMatch _note(RushNote note) => copyWith(log: [...log, note]);

  /// Adds [note] to the [log], for what the controller does (a move).
  RushMatch note(RushNote note) => _note(note);

  // ── Standings ──────────────────────────────────────────────────────────

  /// Better first: more Credits, then more Merits, then more right answers.
  static int compare(RushPlayer a, RushPlayer b) {
    if (a.credits != b.credits) return b.credits.compareTo(a.credits);
    if (a.merits != b.merits) return b.merits.compareTo(a.merits);
    return b.rights.compareTo(a.rights);
  }

  /// Players from first to last; equal players keep their turn order.
  List<RushPlayer> get standings {
    final order = {for (var i = 0; i < players.length; i++) players[i].id: i};
    return [...players]..sort((a, b) {
      final c = compare(a, b);
      return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
    });
  }

  /// [id]'s place from 1; equal players share a place ("1, 1, 3").
  int rankOf(String id) {
    final me = player(id);
    return 1 + players.where((p) => compare(p, me) < 0).length;
  }

  /// The player alone at the top of the Credits from round
  /// [RushRules.bountyFromRound]: beating them in a Duel takes more.
  String? get bountyHolder {
    if (round < RushRules.bountyFromRound) return null;
    final top = players.map((p) => p.credits).reduce(max);
    if (top == 0) return null;
    final leaders = players.where((p) => p.credits == top).toList();
    return leaders.length == 1 ? leaders.single.id : null;
  }

  /// The players in last place (more than one when tied).
  List<RushPlayer> get lastPlace {
    final worst = players.map((p) => rankOf(p.id)).reduce(max);
    return [
      for (final p in players)
        if (rankOf(p.id) == worst) p,
    ];
  }

  // ── Merits, Credits, answers ───────────────────────────────────────────

  RushMatch earnMerits(String id, int amount) => amount <= 0
      ? this
      : _with(id, (p) => p.copyWith(merits: p.merits + amount));

  RushMatch earnCredits(String id, int amount) => amount <= 0
      ? this
      : _with(id, (p) => p.copyWith(credits: p.credits + amount));

  /// Counts an answer of [id] (any question: their turn, studying along,
  /// a space).
  RushMatch answer(String id, {required bool right}) => _with(
    id,
    (p) => p.copyWith(
      answered: p.answered + 1,
      rights: p.rights + (right ? 1 : 0),
    ),
  );

  /// [id]'s Shield takes the loss, if they carry one: true and the Shield
  /// is gone.
  (RushMatch, bool) _shielded(String id) {
    final p = player(id);
    if (!p.items.contains(RushItem.shield)) return (this, false);
    final items = [...p.items]..remove(RushItem.shield);
    return (
      _with(
        id,
        (p) => p.copyWith(items: items),
      )._note(RushNote(RushNoteKind.shieldUsed, id)),
      true,
    );
  }

  /// [id] loses up to [amount] Merits (never below 0), unless a Shield
  /// blocks it.
  RushMatch loseMerits(String id, int amount, {String? to}) {
    final (shielded, blocked) = _shielded(id);
    if (blocked) return shielded;
    final paid = min(amount, player(id).merits);
    var next = _with(id, (p) => p.copyWith(merits: p.merits - paid));
    if (to != null) next = next.earnMerits(to, paid);
    return next;
  }

  // ── Moving ─────────────────────────────────────────────────────────────

  /// The active player moves [steps] forward. Passing or stopping on
  /// Enrollment pays the allowance; passing or stopping on the Canteen
  /// opens it after the space; stopping on a rival's Trap pays its owner.
  RushMatch move(int steps) {
    final id = active.id;
    var next = this;
    for (final at in RushBoard.path(active.position, steps)) {
      if (at == RushBoard.enrollmentIndex) {
        next = next
            .earnMerits(id, RushRules.allowance)
            ._note(
              RushNote(RushNoteKind.allowance, id, amount: RushRules.allowance),
            );
      }
      if (at == RushBoard.canteenIndex) {
        next = next.copyWith(passedCanteen: true);
      }
    }
    return next._stopAt(RushBoard.advance(active.position, steps));
  }

  /// The active player jumps to [to] (Shortcut): nothing is passed.
  RushMatch jump(int to) => _stopAt(to);

  RushMatch _stopAt(int to) {
    final id = active.id;
    var next = _with(id, (p) => p.copyWith(position: to));
    final owner = traps[to];
    if (owner != null && owner != id) {
      final (shielded, blocked) = next._shielded(id);
      final left = {...traps}..remove(to);
      if (blocked) return shielded.copyWith(traps: left);
      final paid = min(RushRules.trapMerits, next.player(id).merits);
      next = next
          .loseMerits(id, RushRules.trapMerits, to: owner)
          .copyWith(traps: left)
          ._note(
            RushNote(RushNoteKind.trapSprung, id, otherId: owner, amount: paid),
          );
    }
    return next;
  }

  // ── Items and the Canteen ──────────────────────────────────────────────

  bool canBuy(String id, RushItem item) {
    final p = player(id);
    return p.hasFreeSlot && p.merits >= item.price;
  }

  RushMatch buy(String id, RushItem item) {
    if (!canBuy(id, item)) throw StateError('Cannot buy ${item.name}');
    return _with(
      id,
      (p) =>
          p.copyWith(merits: p.merits - item.price, items: [...p.items, item]),
    )._note(RushNote(RushNoteKind.bought, id, item: item, amount: item.price));
  }

  bool canBuyCredit(String id) =>
      boughtCredits < RushRules.creditsPerVisit &&
      player(id).merits >= RushRules.creditPrice;

  RushMatch buyCredit(String id) {
    if (!canBuyCredit(id)) throw StateError('Cannot buy a Credit');
    return _with(
          id,
          (p) => p.copyWith(
            merits: p.merits - RushRules.creditPrice,
            credits: p.credits + 1,
          ),
        )
        .copyWith(boughtCredits: boughtCredits + 1)
        ._note(RushNote(RushNoteKind.boughtCredit, id, amount: 1));
  }

  /// The active player can use [item] now: they carry it, have not used
  /// one this turn, and it can act (a Trap needs a space without one, a
  /// Shield works by itself).
  bool canUse(RushItem item) {
    if (finished || itemsUsed >= RushRules.itemsPerTurn) return false;
    if (!active.items.contains(item)) return false;
    return switch (item) {
      RushItem.shield => false,
      RushItem.trap => !traps.containsKey(active.position),
      _ => true,
    };
  }

  /// The active player uses [item]; a Swap trades places with [target].
  RushMatch use(RushItem item, {String? target}) {
    if (!canUse(item)) throw StateError('Cannot use ${item.name}');
    if (item == RushItem.swap && (target == null || target == active.id)) {
      throw ArgumentError.value(target, 'target');
    }
    final id = active.id;
    final items = [...active.items]..remove(item);
    var next = _with(id, (p) => p.copyWith(items: items))
        .copyWith(itemsUsed: itemsUsed + 1, turnItem: item)
        ._note(RushNote(RushNoteKind.itemUsed, id, item: item));
    switch (item) {
      case RushItem.trap:
        next = next
            .copyWith(traps: {...traps, active.position: id})
            ._note(RushNote(RushNoteKind.trapSet, id, amount: active.position));
      case RushItem.swap:
        final mine = active.position;
        final theirs = player(target!).position;
        next = next
            ._with(id, (p) => p.copyWith(position: theirs))
            ._with(target, (p) => p.copyWith(position: mine))
            ._note(RushNote(RushNoteKind.swapped, id, otherId: target));
      case RushItem.notes || RushItem.extraDie || RushItem.shield:
        break;
    }
    return next;
  }

  // ── Spaces ─────────────────────────────────────────────────────────────

  /// Exam Hall: a Credit per right answer, two in Finals week.
  RushMatch examHall(String id, int rights) {
    final credits = rights * RushRules.examCredits * (isFinals ? 2 : 1);
    return earnCredits(
      id,
      credits,
    )._note(RushNote(RushNoteKind.examHall, id, amount: credits));
  }

  /// The Credits a Duel won against [loserId] takes: one, one more in
  /// Finals week, one more from the Bounty holder.
  int duelStake(String loserId) =>
      RushRules.duelCredits +
      (isFinals ? 1 : 0) +
      (bountyHolder == loserId ? 1 : 0);

  /// A Duel between [a] and [b]: more right answers wins, then less time;
  /// all equal is a draw. The winner takes [duelStake] Credits from the
  /// loser, or Merits from the bank when the loser has none or a Shield.
  RushMatch duel(
    String a,
    String b, {
    required int aRights,
    required int bRights,
    required Duration aTime,
    required Duration bTime,
  }) {
    final aWins = aRights != bRights ? aRights > bRights : aTime < bTime;
    if (aRights == bRights && aTime == bTime) {
      return _note(RushNote(RushNoteKind.duelDraw, a, otherId: b));
    }
    final winner = aWins ? a : b;
    final loser = aWins ? b : a;
    final stake = duelStake(loser);
    var next = _with(winner, (p) => p.copyWith(duelsWon: p.duelsWon + 1));
    final (shielded, blocked) = next._shielded(loser);
    final taken = blocked ? 0 : min(stake, next.player(loser).credits);
    if (taken == 0) {
      next = shielded.earnMerits(winner, RushRules.duelMeritsInstead);
    } else {
      next = next
          ._with(loser, (p) => p.copyWith(credits: p.credits - taken))
          .earnCredits(winner, taken);
    }
    return next._note(
      RushNote(RushNoteKind.duelWon, winner, otherId: loser, amount: taken),
    );
  }

  /// Group Study: both right, a Credit each; otherwise Merits for the one
  /// who was right.
  RushMatch groupStudy(
    String a,
    String b, {
    required bool aRight,
    required bool bRight,
  }) {
    if (aRight && bRight) {
      const c = RushRules.groupCredits;
      return earnCredits(a, c)
          .earnCredits(b, c)
          ._with(a, (p) => p.copyWith(groupCredits: p.groupCredits + c))
          ._with(b, (p) => p.copyWith(groupCredits: p.groupCredits + c))
          ._note(RushNote(RushNoteKind.groupStudy, a, otherId: b, amount: c));
    }
    return earnMerits(a, aRight ? RushRules.groupMerits : 0)
        .earnMerits(b, bRight ? RushRules.groupMerits : 0)
        ._note(RushNote(RushNoteKind.groupStudy, a, otherId: b));
  }

  /// Pop Quiz: Merits for every right answer, and a bonus for the fastest
  /// right one ([times] of the right answers only; equal times share it).
  RushMatch popQuiz(Map<String, Duration> times) {
    var next = this;
    for (final id in times.keys) {
      next = next.earnMerits(id, RushRules.popQuizMerits);
    }
    if (times.isEmpty) return next;
    final best = times.values.reduce((a, b) => a < b ? a : b);
    for (final MapEntry(:key, :value) in times.entries) {
      if (value == best) {
        next = next
            .earnMerits(key, RushRules.popQuizFastestBonus)
            ._note(
              RushNote(
                RushNoteKind.popQuiz,
                key,
                amount: RushRules.popQuizMerits + RushRules.popQuizFastestBonus,
              ),
            );
      }
    }
    return next;
  }

  /// Draws the next event card for the active player and does what it can
  /// by itself: Library hours, Lost notes, Fire drill and Scholarship.
  /// Extra credit ([extraCredit]) and Free period (a roll and [move]) need
  /// the controller.
  (RushMatch, RushEventCard) drawEvent(Random random) {
    final deck = events.isEmpty
        ? ([...RushEventCard.values]..shuffle(random))
        : events;
    final card = deck.first;
    final id = active.id;
    var next = copyWith(
      events: deck.sublist(1),
    )._note(RushNote(RushNoteKind.event, id, card: card));
    switch (card) {
      case RushEventCard.libraryHours:
        next = next.earnMerits(id, RushRules.libraryHoursMerits);
      case RushEventCard.lostNotes:
        final had = next.player(id).merits;
        next = next.loseMerits(id, RushRules.lostNotesMerits);
        final lost = had - next.player(id).merits;
        if (lost > 0) {
          next = next._note(
            RushNote(RushNoteKind.lostMerits, id, amount: lost),
          );
        }
      case RushEventCard.fireDrill:
        next = next.copyWith(
          players: [
            for (final p in next.players)
              p.copyWith(
                position: RushBoard.advance(
                  p.position,
                  -RushRules.fireDrillSteps,
                ),
              ),
          ],
        );
      case RushEventCard.scholarship:
        for (final p in next.lastPlace) {
          next = next
              .earnCredits(p.id, RushRules.scholarshipCredits)
              ._note(
                RushNote(
                  RushNoteKind.scholarship,
                  p.id,
                  amount: RushRules.scholarshipCredits,
                ),
              );
        }
      case RushEventCard.extraCredit || RushEventCard.freePeriod:
        break;
    }
    return (next, card);
  }

  /// Extra credit: a Credit for a right answer.
  RushMatch extraCredit(String id, {required bool right}) =>
      right ? earnCredits(id, RushRules.extraCreditCredits) : this;

  // ── Turns and rounds ───────────────────────────────────────────────────

  /// The next player's turn. After the last player the round ends: at
  /// half time everyone's place is kept (Comeback Kid); after the last
  /// round the match is [finished]; otherwise a new round starts, and from
  /// [RushRules.helpFromRound] the player alone in last place gets a free
  /// random item (if they have a free slot).
  RushMatch nextTurn(Random random) {
    if (finished) return this;
    var next = copyWith(
      turn: turn + 1,
      itemsUsed: 0,
      turnItem: null,
      boughtCredits: 0,
      passedCanteen: false,
    );
    if (next.turn < players.length) return next;
    if (round == length.rounds ~/ 2) {
      next = next.copyWith(
        players: [
          for (final p in next.players)
            p.copyWith(halfwayRank: next.rankOf(p.id)),
        ],
      );
    }
    if (round >= length.rounds) {
      return next.copyWith(turn: 0, finished: true);
    }
    next = next.copyWith(turn: 0, round: round + 1);
    if (next.isFinals && !isFinals) {
      next = next._note(RushNote(RushNoteKind.finalsWeek, next.active.id));
    }
    if (next.round >= RushRules.helpFromRound) {
      final last = next.lastPlace;
      if (last.length == 1 && last.single.hasFreeSlot) {
        final item = RushItem.values[random.nextInt(RushItem.values.length)];
        final id = last.single.id;
        next = next
            ._with(id, (p) => p.copyWith(items: [...p.items, item]))
            ._note(RushNote(RushNoteKind.help, id, item: item));
      }
    }
    return next;
  }

  // ── The end ────────────────────────────────────────────────────────────

  /// Who earned each award: the best at it (at least 1), ties to the
  /// better place. Comeback Kid needs a climb since half time.
  Map<RushAward, String> get awards {
    String? best(int Function(RushPlayer p) score) {
      RushPlayer? top;
      for (final p in standings) {
        if (score(p) > 0 && (top == null || score(p) > score(top))) top = p;
      }
      return top?.id;
    }

    int climb(RushPlayer p) =>
        p.halfwayRank == null ? 0 : p.halfwayRank! - rankOf(p.id);

    return {
      for (final (award, id) in [
        (RushAward.topOfTheClass, best((p) => p.rights)),
        (RushAward.duelChampion, best((p) => p.duelsWon)),
        (RushAward.studyBuddy, best((p) => p.groupCredits)),
        (RushAward.comebackKid, best(climb)),
      ])
        award: ?id,
    };
  }

  /// XP [id] earns for the match: per right answer, for finishing, and for
  /// a place in the top three.
  int xpOf(String id) {
    final rank = rankOf(id);
    final place = rank <= RushRules.xpForPlace.length
        ? RushRules.xpForPlace[rank - 1]
        : 0;
    return player(id).rights * RushRules.xpPerRight +
        RushRules.xpForFinishing +
        place;
  }

  /// Study points [id] earns: one for every [RushRules.xpPerStudyPoint] XP.
  int studyPointsOf(String id) => xpOf(id) ~/ RushRules.xpPerStudyPoint;
}
