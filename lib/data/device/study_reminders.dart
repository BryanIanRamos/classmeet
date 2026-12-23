import '../models/onboarding_prefs.dart';

/// When the weekly study reminders go off: a time of day on some weekdays.
///
/// The study routine (99) names the choices only; the clock times and days
/// are provisional (D-25): Morning 8:00, Afternoon 13:00, Evening 19:00;
/// Weekdays are Monday to Friday, a few days a week Monday, Wednesday and
/// Friday.
final class ReminderPlan {
  const ReminderPlan({
    required this.hour,
    required this.minute,
    required this.weekdays,
  });

  /// The plan for the routine's [frequency] and [time].
  factory ReminderPlan.of(StudyFrequency frequency, ReminderTime time) =>
      ReminderPlan(
        hour: switch (time) {
          ReminderTime.morning => 8,
          ReminderTime.afternoon => 13,
          ReminderTime.evening => 19,
        },
        minute: 0,
        weekdays: switch (frequency) {
          StudyFrequency.everyDay => const {
            DateTime.monday,
            DateTime.tuesday,
            DateTime.wednesday,
            DateTime.thursday,
            DateTime.friday,
            DateTime.saturday,
            DateTime.sunday,
          },
          StudyFrequency.weekdays => const {
            DateTime.monday,
            DateTime.tuesday,
            DateTime.wednesday,
            DateTime.thursday,
            DateTime.friday,
          },
          StudyFrequency.fewDaysAWeek => const {
            DateTime.monday,
            DateTime.wednesday,
            DateTime.friday,
          },
        },
      );

  /// 0–23, local time.
  final int hour;
  final int minute;

  /// [DateTime.monday] … [DateTime.sunday].
  final Set<int> weekdays;
}

/// The study reminders of the routine (99, task 10.6).
///
/// On the phone these are local notifications (`LocalStudyReminders`, chosen
/// in `main`). Everywhere else (tests, renders, desktop builds, where the
/// plugin cannot schedule) the app uses [SilentStudyReminders].
abstract interface class StudyReminders {
  /// Asks to show notifications (Android 13+, iOS); true when they are
  /// allowed.
  Future<bool> requestPermission();

  /// Replaces the scheduled reminders with [plan]'s, every week.
  Future<void> schedule(ReminderPlan plan);

  /// Removes every scheduled reminder.
  Future<void> cancel();
}

/// Schedules nothing; remembers the last plan, for tests.
final class SilentStudyReminders implements StudyReminders {
  SilentStudyReminders({this.allowed = true});

  /// What [requestPermission] answers.
  final bool allowed;

  /// The plan of the last [schedule], null after [cancel].
  ReminderPlan? get scheduled => _scheduled;
  ReminderPlan? _scheduled;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> schedule(ReminderPlan plan) async => _scheduled = plan;

  @override
  Future<void> cancel() async => _scheduled = null;
}
