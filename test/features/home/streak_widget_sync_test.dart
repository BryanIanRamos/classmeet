import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/device/home_screen_widgets.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/application/home_providers.dart';
import 'package:classmeet/features/home/application/streak_widget_sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'home_test_helpers.dart' show pumpHome;

/// A Thursday evening.
final _now = DateTime(2026, 12, 10, 19);

ProviderContainer _container(
  SilentHomeScreenWidgets widgets, {
  FakeConfig config = FakeConfig.instant,
}) {
  final container = ProviderContainer(
    overrides: [
      fakeConfigProvider.overrideWithValue(config),
      clockProvider.overrideWithValue(() => _now),
      homeScreenWidgetsProvider.overrideWithValue(widgets),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('the widget shows the streak once it loads', () async {
    final widgets = SilentHomeScreenWidgets();
    final container = _container(widgets);
    container.read(streakWidgetSyncProvider);
    expect(widgets.streak, isNull);

    await container.read(streakProvider.future);
    await Future<void>.delayed(Duration.zero);
    final data = widgets.streak!;
    // The sample: 6 days up to today, Thursday.
    expect(data.title, '6 day streak');
    expect(data.week.map((d) => d.studied), [
      true,
      true,
      true,
      true,
      false,
      false,
      false,
    ]);
    expect(data.todayLabel, 'I reviewed today');
  });

  test('a reloaded streak reaches the widget again', () async {
    final widgets = SilentHomeScreenWidgets();
    final container = _container(widgets);
    container.read(streakWidgetSyncProvider);
    await container.read(streakProvider.future);
    await Future<void>.delayed(Duration.zero);
    final first = widgets.streak;

    container.invalidate(streakProvider);
    await container.read(streakProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(widgets.streak, isNot(same(first)));
  });

  testWidgets('opening Home updates the widget', (tester) async {
    final widgets = SilentHomeScreenWidgets();
    await pumpHome(
      tester,
      overrides: [homeScreenWidgetsProvider.overrideWithValue(widgets)],
    );
    expect(widgets.streak?.title, '6 day streak');
  });

  test('a failed load leaves the widget as it was', () async {
    final widgets = SilentHomeScreenWidgets();
    final container = _container(
      widgets,
      config: const FakeConfig(
        scenario: FakeScenario.error,
        latency: Duration.zero,
      ),
    );
    container.read(streakWidgetSyncProvider);
    await expectLater(container.read(streakProvider.future), throwsA(anything));
    await Future<void>.delayed(Duration.zero);
    expect(widgets.streak, isNull);
  });
}
