import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/screens/study_streak_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('SS1 study streak', (tester) async {
    // A Saturday, as drawn: Monday to Saturday studied, Sunday to come.
    final now = DateTime(2026, 11, 28, 19, 30);
    await renderScreen(
      tester,
      'study-streak/SS1_study_streak',
      const StudyStreakScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        clockProvider.overrideWithValue(() => now),
      ],
    );
  });
}
