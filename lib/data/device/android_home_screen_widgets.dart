import 'package:flutter/services.dart';

import 'home_screen_widgets.dart';

/// The Android "Study streak" home-screen widget (13.7): sends the data over
/// [channel] to `MainActivity`, which keeps it for `StudyStreakWidget` and
/// redraws every placed widget.
///
/// Not unit-tested against the platform; the arguments it sends are
/// ([argumentsOf]).
final class AndroidHomeScreenWidgets implements HomeScreenWidgets {
  const AndroidHomeScreenWidgets();

  static const channel = MethodChannel('app.classmeet/home_widgets');

  /// The `showStreak` call's arguments: the title, the today label, and per
  /// day of the week its letter and whether it was a study day.
  static Map<String, Object> argumentsOf(StreakWidgetData data) => {
    'title': data.title,
    'today': data.todayLabel,
    'letters': [for (final d in data.week) d.letter],
    'studied': [for (final d in data.week) d.studied],
  };

  @override
  Future<void> showStreak(StreakWidgetData data) async {
    try {
      await channel.invokeMethod<void>('showStreak', argumentsOf(data));
    } on MissingPluginException {
      // An engine without the activity's channel (a background isolate):
      // the widget keeps what it showed.
    } on PlatformException {
      // The widget keeps what it showed; the app goes on.
    }
  }
}
