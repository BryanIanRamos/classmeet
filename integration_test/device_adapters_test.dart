import 'package:classmeet/data/device/local_study_reminders.dart';
import 'package:classmeet/data/device/study_reminders.dart';
import 'package:classmeet/data/device/tts_speech_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The phone adapters against the real plugins, which unit tests replace.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('study reminders schedule one per weekday and cancel', (
    tester,
  ) async {
    final plugin = FlutterLocalNotificationsPlugin();
    final reminders = LocalStudyReminders(plugin);
    addTearDown(reminders.cancel);

    await reminders.schedule(
      const ReminderPlan(
        hour: 19,
        minute: 0,
        weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
      ),
    );
    final pending = await plugin.pendingNotificationRequests();
    expect(pending.map((r) => r.id), unorderedEquals([1, 3, 5]));
    expect(pending.map((r) => r.title).toSet(), {LocalStudyReminders.title});

    // A new plan replaces the old one.
    await reminders.schedule(
      const ReminderPlan(hour: 8, minute: 0, weekdays: {DateTime.sunday}),
    );
    final replaced = await plugin.pendingNotificationRequests();
    expect(replaced.map((r) => r.id), [DateTime.sunday]);

    await reminders.cancel();
    expect(await plugin.pendingNotificationRequests(), isEmpty);
  });

  testWidgets('text to speech waits for the end and speeds up', (tester) async {
    final engine = TtsSpeechEngine();
    addTearDown(engine.stop);
    const sentence =
        'A computer accepts data as input, processes it, and produces output.';

    Future<Duration> timed(double rate) async {
      final watch = Stopwatch()..start();
      await engine
          .speak(sentence, rate: rate)
          .timeout(const Duration(seconds: 30));
      return watch.elapsed;
    }

    // The first call also binds the voice, so it is not measured.
    await timed(1);
    final normal = await timed(1);
    final fast = await timed(2);
    debugPrint(
      'Speech at 1x: ${normal.inMilliseconds} ms, 2x: '
      '${fast.inMilliseconds} ms',
    );
    // Waiting for the end means a sentence takes about as long as it is read.
    expect(normal, greaterThan(const Duration(seconds: 2)));
    expect(fast, lessThan(normal * 0.8));
  });
}
