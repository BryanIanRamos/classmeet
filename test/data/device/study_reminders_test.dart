import 'package:classmeet/data/device/local_study_reminders.dart';
import 'package:classmeet/data/device/study_reminders.dart';
import 'package:classmeet/data/models/onboarding_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  group('ReminderPlan.of (D-25)', () {
    test('morning, afternoon and evening are 8:00, 13:00 and 19:00', () {
      for (final (time, hour) in [
        (ReminderTime.morning, 8),
        (ReminderTime.afternoon, 13),
        (ReminderTime.evening, 19),
      ]) {
        final plan = ReminderPlan.of(StudyFrequency.everyDay, time);
        expect((plan.hour, plan.minute), (hour, 0), reason: time.name);
      }
    });

    test('every day, weekdays and a few days a week', () {
      Set<int> days(StudyFrequency f) =>
          ReminderPlan.of(f, ReminderTime.morning).weekdays;
      expect(days(StudyFrequency.everyDay), hasLength(7));
      expect(days(StudyFrequency.weekdays), {
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
      });
      expect(days(StudyFrequency.fewDaysAWeek), {
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      });
    });
  });

  group('SilentStudyReminders', () {
    test('keeps the last plan until cancelled and answers as told', () async {
      final reminders = SilentStudyReminders();
      final plan = ReminderPlan.of(
        StudyFrequency.weekdays,
        ReminderTime.evening,
      );
      expect(await reminders.requestPermission(), isTrue);
      await reminders.schedule(plan);
      expect(reminders.scheduled, same(plan));
      await reminders.cancel();
      expect(reminders.scheduled, isNull);
      expect(
        await SilentStudyReminders(allowed: false).requestPermission(),
        isFalse,
      );
    });
  });

  group('nextReminderAt', () {
    setUpAll(tz_data.initializeTimeZones);

    test('later today is today; a time gone by waits a week', () {
      final manila = tz.getLocation('Asia/Manila');
      // Monday 7 December 2026, 9:00.
      final now = tz.TZDateTime(manila, 2026, 12, 7, 9);
      expect(
        nextReminderAt(now, DateTime.monday, 19, 0),
        tz.TZDateTime(manila, 2026, 12, 7, 19),
      );
      expect(
        nextReminderAt(now, DateTime.monday, 8, 0),
        tz.TZDateTime(manila, 2026, 12, 14, 8),
      );
      expect(
        nextReminderAt(now, DateTime.wednesday, 8, 0),
        tz.TZDateTime(manila, 2026, 12, 9, 8),
      );
      expect(
        nextReminderAt(now, DateTime.sunday, 13, 0),
        tz.TZDateTime(manila, 2026, 12, 13, 13),
      );
    });

    test('keeps the clock hour across a daylight-saving change', () {
      final newYork = tz.getLocation('America/New_York');
      // Saturday 7 March 2026; the clocks go forward on Sunday 8 March.
      final now = tz.TZDateTime(newYork, 2026, 3, 7, 20);
      final next = nextReminderAt(now, DateTime.sunday, 8, 0);
      expect((next.month, next.day, next.hour, next.minute), (3, 8, 8, 0));
    });
  });
}
