import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/course_overview_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  const screen = CourseOverviewScreen(courseId: 'ite13');

  testWidgets('85 course overview', (tester) async {
    await renderScreen(
      tester,
      'study/85_course_overview',
      screen,
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true,
    );
  });

  // States the design does not show (GAP-21): no reference, for a look only.
  testWidgets('85 course overview (no reviewers)', (tester) async {
    await renderScreen(
      tester,
      'study/85_course_overview_empty',
      screen,
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.empty,
            latency: Duration.zero,
          ),
        ),
      ],
    );
  });

  testWidgets('85 course overview (error)', (tester) async {
    await renderScreen(
      tester,
      'study/85_course_overview_error',
      screen,
      overrides: [
        fakeConfigProvider.overrideWithValue(
          const FakeConfig(
            scenario: FakeScenario.error,
            latency: Duration.zero,
          ),
        ),
      ],
    );
  });
}
