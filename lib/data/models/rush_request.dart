/// What the host of a match with friends asks a person (D-36, D-37,
/// D-52), and what comes back. The host's phone runs the match; a person's
/// choices and answers reach it as replies to its requests, each with a
/// time limit. Values travel as names (a difficulty's, an item's) and ids,
/// the way they would over the network.
library;

/// What a request asks for.
enum RushRequestKind {
  /// Their turn: an item to use first (optional), then a difficulty.
  turn,

  /// A question: an option, or a typed answer.
  answer,

  /// A rival for a Duel, or a partner for Group Study: a player's id. Or
  /// one of named [RushRequest.options], such as Summit Climb's gear at a
  /// camp: its name.
  pick,

  /// The Canteen: what to buy, in order.
  shop,
}

/// A request to one person.
final class RushRequest {
  const RushRequest({
    required this.playerId,
    required this.kind,
    required this.round,
    required this.limit,
    this.options = const [],
    this.difficulty,
    this.typed = false,
    this.correctOption,
    this.rightText,
    this.suggested,
  });

  final String playerId;
  final RushRequestKind kind;

  /// The match's round, from 1.
  final int round;

  /// How long they have; the host goes on without them after it.
  final Duration limit;

  /// The choices: difficulties (turn), option texts (answer), player ids
  /// or names (pick), or what the Canteen sells them (shop: item names,
  /// `credit`).
  final List<String> options;

  /// The question's difficulty (answer).
  final String? difficulty;

  /// Whether the answer is typed rather than picked (answer).
  final bool typed;

  /// The right option, or the expected typed answer. They stay on the
  /// host: the stand-in people of the fake answer with them, and the
  /// backend never sends them to the person.
  final int? correctOption;
  final String? rightText;

  /// What a computer classmate would choose here, for the fake's stand-in
  /// people.
  final RushReply? suggested;
}

/// A person's reply.
final class RushReply {
  const RushReply({
    this.choice,
    this.item,
    this.target,
    this.option,
    this.text,
    this.buys = const [],
    this.took = Duration.zero,
  });

  /// Turn: the difficulty's name. Pick: the player's id, or the option.
  final String? choice;

  /// Turn: the item used before choosing, and its target (a Swap).
  final String? item;
  final String? target;

  /// Answer: the option picked, or the text typed.
  final int? option;
  final String? text;

  /// Shop: what they bought, in order (item names, `credit`).
  final List<String> buys;

  /// How long they took.
  final Duration took;

  RushReply withTook(Duration took) => RushReply(
    choice: choice,
    item: item,
    target: target,
    option: option,
    text: text,
    buys: buys,
    took: took,
  );
}
