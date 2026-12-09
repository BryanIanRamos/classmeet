import '../models/streak.dart';

/// One day of the "Study streak" home-screen widget's week (13.7, AP5): its
/// letter ("M"), and whether the student studied that day (a bolt in a Sage
/// circle) or not (the letter).
final class StreakWidgetDay {
  const StreakWidgetDay({required this.letter, required this.studied});

  final String letter;
  final bool studied;
}

/// What the "Study streak" home-screen widget shows (13.7, AP5 5567:6142):
/// "4 day streak", this week Monday to Sunday, and whether the student
/// studied today ("I reviewed today").
final class StreakWidgetData {
  const StreakWidgetData({
    required this.days,
    required this.week,
    required this.studiedToday,
  });

  /// The widget's data for [streak] on the day of [now].
  factory StreakWidgetData.of(Streak streak, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    return StreakWidgetData(
      days: streak.days,
      week: [
        for (var i = 0; i < 7; i++)
          StreakWidgetDay(
            letter: weekLetters[i],
            studied: streak.studiedOn(
              DateTime(monday.year, monday.month, monday.day + i),
            ),
          ),
      ],
      studiedToday: streak.studiedOn(today),
    );
  }

  /// Monday to Sunday.
  static const weekLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final int days;

  /// Monday to Sunday of this week.
  final List<StreakWidgetDay> week;
  final bool studiedToday;

  /// "4 day streak" (AP5); "1 day streak".
  String get title => '$days day streak';

  /// "I reviewed today", or the nudge when today is still open (INC-107).
  String get todayLabel =>
      studiedToday ? 'I reviewed today' : 'Not reviewed yet today';
}

/// The app's home-screen widgets (13.7).
///
/// On Android this is the "Study streak" widget (`AndroidHomeScreenWidgets`,
/// chosen in `main`); everywhere else (tests, renders, desktop and iOS
/// builds, which have no widget yet) the app uses
/// [SilentHomeScreenWidgets].
abstract interface class HomeScreenWidgets {
  /// Shows [data] on the "Study streak" widgets the student placed.
  Future<void> showStreak(StreakWidgetData data);
}

/// Shows nothing; remembers the last data, for tests.
final class SilentHomeScreenWidgets implements HomeScreenWidgets {
  /// What the last [showStreak] got.
  StreakWidgetData? get streak => _streak;
  StreakWidgetData? _streak;

  @override
  Future<void> showStreak(StreakWidgetData data) async => _streak = data;
}
