import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/screens/talon_history_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  testWidgets('AH4 talon history', (tester) async {
    final now = DateTime(2026, 11, 24, 19, 30);
    await renderScreen(
      tester,
      'account-home/AH4_talon_history',
      const TalonHistoryScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        clockProvider.overrideWithValue(() => now),
      ],
    );
  });
}
