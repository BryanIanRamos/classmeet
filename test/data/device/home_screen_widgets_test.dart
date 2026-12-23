import 'package:classmeet/data/device/android_home_screen_widgets.dart';
import 'package:classmeet/data/device/home_screen_widgets.dart';
import 'package:classmeet/data/models/streak.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Thursday.
final _thursday = DateTime(2026, 12, 10, 21, 15);

Streak _studied(List<int> decemberDays, {int days = 4}) => Streak(
  days: days,
  studiedDays: [for (final d in decemberDays) DateTime(2026, 12, d)],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StreakWidgetData.of', () {
    test('AP5: four days studied Monday to Thursday, then T F S', () {
      final data = StreakWidgetData.of(_studied([7, 8, 9, 10]), _thursday);
      expect(data.title, '4 day streak');
      expect(data.week.map((d) => d.letter), [
        'M',
        'T',
        'W',
        'T',
        'F',
        'S',
        'S',
      ]);
      expect(data.week.map((d) => d.studied), [
        true,
        true,
        true,
        true,
        false,
        false,
        false,
      ]);
      expect(data.studiedToday, isTrue);
      expect(data.todayLabel, 'I reviewed today');
    });

    test('days before this Monday stay out of the week', () {
      // Studied Friday to Wednesday: last week's days are not this week's.
      final data = StreakWidgetData.of(
        _studied([4, 5, 6, 7, 8, 9], days: 6),
        _thursday,
      );
      expect(data.week.take(4).map((d) => d.studied), [
        true,
        true,
        true,
        false,
      ]);
      expect(data.studiedToday, isFalse);
      expect(data.todayLabel, 'Not reviewed yet today');
    });

    test('on a Sunday the whole week is behind', () {
      final data = StreakWidgetData.of(
        _studied([7, 8, 9, 10, 11, 12, 13], days: 7),
        DateTime(2026, 12, 13, 8),
      );
      expect(data.week.every((d) => d.studied), isTrue);
      expect(data.title, '7 day streak');
    });

    test('a Monday starts a new week across a month end', () {
      final data = StreakWidgetData.of(
        Streak(
          days: 2,
          studiedDays: [DateTime(2026, 11, 30), DateTime(2026, 11, 29)],
        ),
        DateTime(2026, 11, 30, 9),
      );
      expect(data.week.map((d) => d.studied), [
        true,
        false,
        false,
        false,
        false,
        false,
        false,
      ]);
    });
  });

  test('SilentHomeScreenWidgets remembers the last data', () async {
    final widgets = SilentHomeScreenWidgets();
    expect(widgets.streak, isNull);
    final data = StreakWidgetData.of(_studied([7]), _thursday);
    await widgets.showStreak(data);
    expect(widgets.streak, same(data));
  });

  group('AndroidHomeScreenWidgets', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(
      () => messenger.setMockMethodCallHandler(
        AndroidHomeScreenWidgets.channel,
        null,
      ),
    );

    test('sends showStreak with the title, label, letters and days', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(AndroidHomeScreenWidgets.channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      await const AndroidHomeScreenWidgets().showStreak(
        StreakWidgetData.of(_studied([7, 8, 9, 10]), _thursday),
      );
      expect(calls, hasLength(1));
      expect(calls.single.method, 'showStreak');
      expect(calls.single.arguments, {
        'title': '4 day streak',
        'today': 'I reviewed today',
        'letters': ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
        'studied': [true, true, true, true, false, false, false],
      });
    });

    test('a platform error or a missing channel does not throw', () async {
      final data = StreakWidgetData.of(_studied([10]), _thursday);
      // No handler: MissingPluginException.
      await const AndroidHomeScreenWidgets().showStreak(data);
      messenger.setMockMethodCallHandler(
        AndroidHomeScreenWidgets.channel,
        (_) async => throw PlatformException(code: 'nope'),
      );
      await const AndroidHomeScreenWidgets().showStreak(data);
    });
  });
}
