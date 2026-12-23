import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../data/device/home_screen_widgets.dart';
import '../../../data/providers.dart';
import 'home_providers.dart';

/// Keeps the "Study streak" home-screen widget (13.7) in step with the
/// streak: whenever [streakProvider] has a value, the widget shows it, as of
/// the app clock. A failed load leaves the widget as it was.
///
/// Watched by the Home dashboard and the Study Streak page, which load the
/// streak anyway; once started it stays on, so a later reload reaches the
/// widget too.
final streakWidgetSyncProvider = Provider<void>((ref) {
  ref.listen(streakProvider, (_, next) {
    final streak = next.value;
    if (streak == null) return;
    final now = ref.read(clockProvider)();
    ref
        .read(homeScreenWidgetsProvider)
        .showStreak(StreakWidgetData.of(streak, now))
        .ignore();
  }, fireImmediately: true);
});
