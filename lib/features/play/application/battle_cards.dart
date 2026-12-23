import 'dart:math';

/// The cards of a Quiz Battle (D-40): bought at the card stops with the
/// match's points and played one per stop. Our own names and look.
enum BattleCard {
  /// Blocks the next hit on you.
  shield('Shield', 2, 'Blocks the next hit on you.'),

  /// The friend's next answer unlocks [BattleCardRules.freezeSeconds] late.
  freeze('Freeze', 2, "Your friend's next answer unlocks 5 seconds late."),

  /// Your next question is easier.
  hint('Hint', 2, 'Your next question is easier.'),

  /// One heart back.
  heal('Heal', 3, 'Get 1 heart back.'),

  /// Takes a heart from the friend at once.
  strike('Strike', 4, 'Your friend loses 1 heart now.'),

  /// The next hit on you lands on the friend instead.
  reverse('Reverse', 4, 'The next hit on you lands on your friend.'),

  /// Your next winning answer hits twice.
  powerStrike('Power strike', 4, 'Your next winning answer hits twice.');

  const BattleCard(this.label, this.price, this.effect);

  final String label;

  /// Points it costs at a stop (the first stop's cards are free).
  final int price;

  /// What it does, in a sentence.
  final String effect;

  /// The card named [name] (as it travels in a room request), or null.
  static BattleCard? named(String? name) {
    for (final card in values) {
      if (card.name == name) return card;
    }
    return null;
  }

  /// Played at a stop, it takes effect before any Strike of that stop.
  bool get guardsFirst => this != strike;
}

/// Every number of the cards in one place (D-40): first guesses, to tune
/// after the user plays (32.3).
abstract final class BattleCardRules {
  /// Hearts each in a Quiz Battle (a solo Boss Fight keeps 5).
  static const hearts = 8;

  /// Questions between the stops: a stop, 3 questions, a stop, 2, a stop,
  /// then 1 between stops for the rest of the match.
  static const gaps = [3, 2];
  static const lastGap = 1;

  /// How long a stop lasts, for both at once.
  static const stopSeconds = 15;

  /// Cards offered at a stop.
  static const offers = 3;

  /// Cards a hand holds at most.
  static const handLimit = 3;

  /// The first stop: pick one of these, for free.
  static const freeCards = [
    BattleCard.shield,
    BattleCard.freeze,
    BattleCard.hint,
  ];

  /// Points for a round: right and faster (or right alone, or the same
  /// second as the friend), right but slower, wrong.
  static const pointsFirst = 2;
  static const pointsSecond = 1;
  static const pointsWrong = 0;

  /// The late start of a frozen answer.
  static const freezeSeconds = 5;

  /// Hearts a Power strike's winning answer takes.
  static const powerHits = 2;

  /// Hearts a Strike card or Heal card moves.
  static const strikeHits = 1;
  static const healHearts = 1;

  /// Whether a card stop comes before question [questionNo] (from 1).
  static bool stopBefore(int questionNo) {
    var at = 1;
    for (final gap in gaps) {
      if (questionNo == at) return true;
      if (questionNo < at) return false;
      at += gap;
    }
    return questionNo >= at && (questionNo - at) % lastGap == 0;
  }

  /// The number of the stop before question [questionNo] (from 1), counting
  /// the stops before it too.
  static int stopNoBefore(int questionNo) {
    var count = 0;
    for (var q = 1; q <= questionNo; q++) {
      if (stopBefore(q)) count++;
    }
    return count;
  }

  /// Three different cards at random for a paid stop.
  static List<BattleCard> offersOf(Random random) =>
      ([...BattleCard.values]..shuffle(random)).take(offers).toList();
}

/// One side of a Quiz Battle: hearts, the match's points, the cards in hand
/// and the effects waiting to happen.
final class BattleSide {
  const BattleSide({
    this.hearts = BattleCardRules.hearts,
    this.points = 0,
    this.hand = const [],
    this.shield = false,
    this.reverse = false,
    this.power = false,
    this.frozen = false,
    this.hinted = false,
    this.rightAnswers = 0,
    this.played = 0,
  });

  final int hearts;

  /// Points to buy cards with: this match only, never Talons or study
  /// points.
  final int points;
  final List<BattleCard> hand;

  /// A Shield is up: it blocks the next hit.
  final bool shield;

  /// A Reverse is up: the next hit lands on the other side.
  final bool reverse;

  /// A Power strike is up: the next winning answer hits twice.
  final bool power;

  /// The other side's Freeze: this side's next answer unlocks late.
  final bool frozen;

  /// A Hint is up: this side's next question is easier.
  final bool hinted;
  final int rightAnswers;

  /// Cards played so far.
  final int played;

  bool get handFull => hand.length >= BattleCardRules.handLimit;

  BattleSide copyWith({
    int? hearts,
    int? points,
    List<BattleCard>? hand,
    bool? shield,
    bool? reverse,
    bool? power,
    bool? frozen,
    bool? hinted,
    int? rightAnswers,
    int? played,
  }) => BattleSide(
    hearts: hearts ?? this.hearts,
    points: points ?? this.points,
    hand: hand ?? this.hand,
    shield: shield ?? this.shield,
    reverse: reverse ?? this.reverse,
    power: power ?? this.power,
    frozen: frozen ?? this.frozen,
    hinted: hinted ?? this.hinted,
    rightAnswers: rightAnswers ?? this.rightAnswers,
    played: played ?? this.played,
  );

  /// Whether [card] would do something now, played by this side against
  /// [other]: no second Shield while one is up, no Heal at full hearts.
  bool canPlay(BattleCard card, BattleSide other) => switch (card) {
    BattleCard.shield => !shield,
    BattleCard.reverse => !reverse,
    BattleCard.powerStrike => !power,
    BattleCard.hint => !hinted,
    BattleCard.freeze => !other.frozen,
    BattleCard.heal => hearts < BattleCardRules.hearts,
    BattleCard.strike => true,
  };

  /// This side with [card] out of its hand (the first one like it).
  BattleSide without(BattleCard card) {
    final i = hand.indexOf(card);
    if (i < 0) return this;
    return copyWith(hand: [...hand]..removeAt(i), played: played + 1);
  }
}

/// A hit, as it landed: who struck, on whom it ended (a Reverse sends it
/// back), how many hearts it took (none when a Shield blocked it), and
/// whether it came from a Strike card.
final class BattleHit {
  const BattleHit({
    required this.byMe,
    required this.onMe,
    required this.hearts,
    this.blocked = false,
    this.returned = false,
    this.card = false,
  });

  /// The user struck it (a right answer or a Strike card).
  final bool byMe;

  /// It ended on the user.
  final bool onMe;

  /// Hearts it took.
  final int hearts;

  /// A Shield stopped it.
  final bool blocked;

  /// A Reverse sent it back.
  final bool returned;

  /// A Strike card, not an answer.
  final bool card;

  /// Lands a hit of [hearts] from [attacker] on [target]: the target's
  /// Reverse sends it back once (a returned hit can't be returned again),
  /// then a Shield on the side it ends on blocks it. Returns both sides
  /// after it (the attacker's first) and the hit.
  static (BattleSide, BattleSide, BattleHit) land({
    required BattleSide attacker,
    required BattleSide target,
    required bool byMe,
    required int hearts,
    bool card = false,
  }) {
    var from = attacker;
    var to = target;
    var onMe = !byMe;
    var returned = false;
    if (to.reverse) {
      to = to.copyWith(reverse: false);
      returned = true;
      onMe = !onMe;
      final swap = from;
      from = to;
      to = swap;
    }
    // [to] is now the side the hit ends on, [from] the other one.
    final BattleHit hit;
    if (to.shield) {
      to = to.copyWith(shield: false);
      hit = BattleHit(
        byMe: byMe,
        onMe: onMe,
        hearts: 0,
        blocked: true,
        returned: returned,
        card: card,
      );
    } else {
      final taken = min(hearts, to.hearts);
      to = to.copyWith(hearts: to.hearts - taken);
      hit = BattleHit(
        byMe: byMe,
        onMe: onMe,
        hearts: taken,
        returned: returned,
        card: card,
      );
    }
    return returned ? (to, from, hit) : (from, to, hit);
  }
}

/// The friend's choices at a stop when a computer chooses for them (the
/// fake's stand-in people, and a friend whose phone doesn't answer gets
/// nothing): buy the best card it can afford, then play the best one.
abstract final class BattleCardBot {
  /// Most wanted first.
  static const _wants = [
    BattleCard.strike,
    BattleCard.powerStrike,
    BattleCard.heal,
    BattleCard.shield,
    BattleCard.reverse,
    BattleCard.freeze,
    BattleCard.hint,
  ];

  /// What [side] buys from [offers] ([free]: one card, no price), and the
  /// card it plays against [other] (null: none).
  static (List<BattleCard>, BattleCard?) choose({
    required BattleSide side,
    required BattleSide other,
    required List<BattleCard> offers,
    required bool free,
  }) {
    final buys = <BattleCard>[];
    var points = side.points;
    final hand = [...side.hand];
    for (final card in _wants) {
      if (!offers.contains(card) || hand.length >= BattleCardRules.handLimit) {
        continue;
      }
      final price = free ? 0 : card.price;
      if (price > points) continue;
      buys.add(card);
      hand.add(card);
      points -= price;
      // One card a stop: it keeps points for a better one later.
      break;
    }
    final after = side.copyWith(hand: hand, points: points);
    final play = _wants
        .where((c) => hand.contains(c) && after.canPlay(c, other))
        .firstOrNull;
    return (buys, play);
  }
}
