import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/planner/presentation/screens/add_exam_screen.dart';
import 'package:classmeet/features/planner/presentation/screens/study_planner_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Planning v2 (Phase 21): the study planner (AP6) and add exam (AP7). The
/// clock sits on a Thursday morning, like the designs' "today".
void main() {
  final thursday = DateTime(2026, 11, 26, 9, 41);
  for (final (name, page) in <(String, Widget)>[
    ('bf-account-planning/AP6_study_planner', const StudyPlannerScreen()),
    ('bf-account-planning/AP7_add_exam_or_quiz', const AddExamScreen()),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        page,
        overrides: [
          fakeConfigProvider.overrideWithValue(FakeConfig.instant),
          clockProvider.overrideWithValue(() => thursday),
        ],
      );
    });
  }
}
