import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/your_materials_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  final now = DateTime(2026, 11, 24, 19, 30);
  for (final (name, page) in [
    ('classes-study/CS4_reviewers_your_reviewers', MaterialToolPage.reviewers),
    ('classes-study/CS8_mind_maps_your_mind_maps', MaterialToolPage.mindMaps),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        YourMaterialsScreen(page: page),
        overrides: [
          fakeConfigProvider.overrideWithValue(FakeConfig.instant),
          clockProvider.overrideWithValue(() => now),
        ],
      );
    });
  }
}
