/// The line that shows what the player answered after a miss, beside the
/// right answer, in every game.
abstract final class YourAnswer {
  /// "Your answer: Monitor".
  static String of(String given) => 'Your answer: $given';

  /// A miss where the time ran out before an answer.
  static const none = 'Your answer: none, time ran out';

  /// [of] for an answer, [none] without one.
  static String lineOf(String? given) => given == null ? none : of(given);
}
