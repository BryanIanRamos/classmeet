/// The study streak card (8) and the Study Streak page (SS1).
final class Streak {
  const Streak({
    required this.days,
    this.freezesLeft = 0,
    this.studiedDays = const [],
  });

  final int days;

  /// "1 streak freeze left".
  final int freezesLeft;

  /// The days studied lately, at least this week's, each at midnight (SS1's
  /// day circles).
  final List<DateTime> studiedDays;

  /// Whether [day] (any time of it) was a study day.
  bool studiedOn(DateTime day) => studiedDays.any(
    (d) => d.year == day.year && d.month == day.month && d.day == day.day,
  );

  Streak copyWith({int? days, int? freezesLeft, List<DateTime>? studiedDays}) {
    return Streak(
      days: days ?? this.days,
      freezesLeft: freezesLeft ?? this.freezesLeft,
      studiedDays: studiedDays ?? this.studiedDays,
    );
  }
}
