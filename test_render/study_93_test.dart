import 'package:classmeet/core/clock.dart';
import 'package:classmeet/core/widgets/layout/screen_background.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/study_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/my_classes_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

void main() {
  const body = Scaffold(body: ScreenBackground(child: MyClassesTab()));

  // The whole frame: the Study screen on its My Classes tab (header and tab bar;
  // the bottom nav belongs to the shell, so it is not in the render).
  testWidgets('93 study classes (frame)', (tester) async {
    await renderScreen(
      tester,
      'study/93_study_classes',
      const StudyScreen(tab: StudyScreen.classesTab),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        // The design's "Good evening".
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 24, 19, 30)),
      ],
      fullPage: true,
    );
  });

  testWidgets('93 study classes (tab body)', (tester) async {
    // The body only, on the doodle background, as the Study screen hosts it.
    await renderScreen(
      tester,
      'study/93_study_classes_body',
      body,
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      fullPage: true,
    );
  });

  // States the design does not show (GAP-21): no reference, for a look only.
  testWidgets('93 study classes (empty)', (tester) async {
    await renderScreen(
      tester,
      'study/93_study_classes_body_empty',
      body,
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

  testWidgets('93 study classes (error)', (tester) async {
    await renderScreen(
      tester,
      'study/93_study_classes_body_error',
      body,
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
