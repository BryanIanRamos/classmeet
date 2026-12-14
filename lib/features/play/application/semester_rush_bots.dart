import 'dart:math';

import 'semester_rush_board.dart';
import 'semester_rush_match.dart';
import 'semester_rush_rules.dart';

/// How a computer classmate plays Semester Rush (D-34), until real players
/// can join: it answers right at its level's rate, takes a few seconds,
/// plays safe when ahead and bold when behind, and shops for a Credit
/// first.
abstract final class RushBots {
  /// Seconds a computer classmate takes to answer, at least and at most.
  static const minSeconds = 3;
  static const maxSeconds = 12;

  /// The names computer classmates get, in order.
  static const names = ['Mika', 'Jun', 'Bea', 'Rafa', 'Lia'];

  /// Whether [level] answers right at [difficulty], and how long it takes
  /// (always inside the question's [seconds]).
  static (bool, Duration) answer(
    RushLevel level,
    RushDifficulty difficulty,
    Random random, {
    int? seconds,
  }) {
    final right = random.nextDouble() < level.accuracyAt(difficulty);
    final limit = min(maxSeconds, (seconds ?? difficulty.seconds) - 1);
    final taken = minSeconds + random.nextInt(max(1, limit - minSeconds + 1));
    return (right, Duration(seconds: min(taken, limit)));
  }

  /// The difficulty [id] picks from [allowed]: Easy when alone in first
  /// place, Hard when in the bottom half, otherwise Medium; the nearest one
  /// the quiz allows.
  static RushDifficulty difficulty(
    RushMatch match,
    String id,
    Set<RushDifficulty> allowed,
  ) {
    final rank = match.rankOf(id);
    final leads =
        rank == 1 && match.standings[1].credits < match.player(id).credits;
    final wanted = leads
        ? RushDifficulty.easy
        : rank > (match.players.length + 1) ~/ 2
        ? RushDifficulty.hard
        : RushDifficulty.medium;
    final order = [
      wanted,
      RushDifficulty.medium,
      RushDifficulty.easy,
      RushDifficulty.hard,
    ];
    return order.firstWhere(allowed.contains, orElse: () => wanted);
  }

  /// The item [id] uses at the start of its turn, if any (it is the active
  /// player): an Extra die always; a Swap with the rival nearest before an
  /// Exam Hall when that is nearer than its own; a Trap on a space worth
  /// stopping on.
  static (RushItem, String?)? item(RushMatch match) {
    final me = match.active;
    if (match.canUse(RushItem.extraDie)) return (RushItem.extraDie, null);
    if (match.canUse(RushItem.swap)) {
      int toExam(int at) =>
          (RushBoard.nextExamHall(at) - at) % RushBoard.length;
      final rivals = match.rivalsOf(me.id)
        ..sort((a, b) => toExam(a.position).compareTo(toExam(b.position)));
      if (rivals.isNotEmpty &&
          toExam(rivals.first.position) < toExam(me.position)) {
        return (RushItem.swap, rivals.first.id);
      }
    }
    if (match.canUse(RushItem.trap) &&
        RushBoard.spaceAt(me.position) != RushSpace.study) {
      return (RushItem.trap, null);
    }
    return null;
  }

  /// Uses Notes on its own question when it carries them and the question
  /// is not true or false.
  static bool usesNotes(RushMatch match, RushDifficulty difficulty) =>
      difficulty != RushDifficulty.easy && match.canUse(RushItem.notes);

  /// What [id] buys at the Canteen: a Credit when it can, then a Shield if
  /// it has none, then Notes, then an Extra die, while the Merits and the
  /// slots last.
  static RushMatch shop(RushMatch match, String id) =>
      applyBuys(match, id, shoppingList(match, id));

  /// A Credit, in a shopping list.
  static const credit = 'credit';

  /// What [shop] buys for [id], in order: [credit] or an item's name. A
  /// person's Canteen request suggests it (D-36).
  static List<String> shoppingList(RushMatch match, String id) {
    final buys = <String>[];
    var next = match;
    if (next.canBuyCredit(id)) {
      next = next.buyCredit(id);
      buys.add(credit);
    }
    for (final item in const [
      RushItem.shield,
      RushItem.notes,
      RushItem.extraDie,
    ]) {
      final carries = next.player(id).items.contains(item);
      if (item == RushItem.shield && carries) continue;
      if (next.canBuy(id, item)) {
        next = next.buy(id, item);
        buys.add(item.name);
      }
    }
    return buys;
  }

  /// Buys [buys] for [id] in order ([credit] or items' names), skipping
  /// what they cannot buy by then.
  static RushMatch applyBuys(RushMatch match, String id, List<String> buys) {
    var next = match;
    for (final name in buys) {
      if (name == credit) {
        if (next.canBuyCredit(id)) next = next.buyCredit(id);
        continue;
      }
      final item = RushItem.values.asNameMap()[name];
      if (item != null && next.canBuy(id, item)) next = next.buy(id, item);
    }
    return next;
  }

  /// The rival [id] Duels: the Bounty holder, else the best placed rival.
  static String duelRival(RushMatch match, String id) {
    final bounty = match.bountyHolder;
    if (bounty != null && bounty != id) return bounty;
    return match.standings.firstWhere((p) => p.id != id).id;
  }

  /// The partner [id] studies with: the worst placed rival.
  static String groupPartner(RushMatch match, String id) =>
      match.standings.lastWhere((p) => p.id != id).id;
}
