import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'study_reminders.dart';

/// Study reminders as local notifications on Android and iOS (task 10.6).
///
/// Each weekday of the plan gets one notification that repeats every week at
/// the plan's local time (`DateTimeComponents.dayOfWeekAndTime`), with the
/// weekday as its id. Android delivers them inexactly while idle, so the app
/// needs no exact-alarm permission, and the plugin's boot receiver keeps them
/// after a restart. The copy is provisional (D-25).
///
/// Not unit-tested (the plugin needs its platform); [nextReminderAt] is.
/// Check on the emulator: the permission prompt after step 99, one
/// notification at the chosen time.
final class LocalStudyReminders implements StudyReminders {
  LocalStudyReminders([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _ready;

  static const title = 'Time to study';
  static const body = 'A few minutes today keeps your routine going.';

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'study_reminders',
      'Study reminders',
      channelDescription: 'Reminders at the study time you chose.',
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Loads the time zones, sets the phone's own and starts the plugin once.
  Future<void> _init() => _ready ??= () async {
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // The routine asks when it is done, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
    );
  }();

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            sound: true,
            badge: true,
          ) ??
          false;
    }
    return false;
  }

  @override
  Future<void> schedule(ReminderPlan plan) async {
    await cancel();
    final now = tz.TZDateTime.now(tz.local);
    for (final weekday in plan.weekdays) {
      await _plugin.zonedSchedule(
        id: weekday,
        title: title,
        body: body,
        scheduledDate: nextReminderAt(now, weekday, plan.hour, plan.minute),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancelAll();
  }
}

/// The first [weekday] at [hour]:[minute] after [now], in [now]'s time zone
/// (a reminder for later today is today's).
tz.TZDateTime nextReminderAt(
  tz.TZDateTime now,
  int weekday,
  int hour,
  int minute,
) {
  var day = 0;
  while (true) {
    // Built from the date, so a daylight-saving change keeps the hour.
    final at = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + day,
      hour,
      minute,
    );
    if (at.weekday == weekday && at.isAfter(now)) return at;
    day++;
  }
}
