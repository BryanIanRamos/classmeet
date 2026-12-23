import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/study/presentation/screens/flashcards_screen.dart';
import 'package:classmeet/features/study/presentation/screens/mind_map_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_summary_screen.dart';
import 'package:classmeet/features/study/presentation/screens/worked_example_screen.dart';
import 'package:classmeet/features/study/presentation/screens/your_materials_screen.dart';
import 'package:flutter/widgets.dart';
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

  testWidgets('classes-study/CS9_osi_model_mind_map_osi_model', (tester) async {
    await renderScreen(
      tester,
      'classes-study/CS9_osi_model_mind_map_osi_model',
      const MindMapScreen(materialId: 'osi-model-mind-map'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        clockProvider.overrideWithValue(() => now),
      ],
    );
  });

  // CS10 and CS11: the week-1 reviewer's summary and worked example.
  for (final (name, page) in <(String, Widget)>[
    (
      'classes-study/CS10_computer_basics',
      const ReaderSummaryScreen(materialId: 'week-1'),
    ),
    (
      'classes-study/CS11_computer_basics_from_keystroke_to_screen',
      const WorkedExampleScreen(materialId: 'week-1'),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        page,
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      );
    });
  }

  // CS6 and CS7: the Flashcards tool's deck on each side. The flip frames
  // (FF1/FF2) are checked by the widget test at the edge-on point.
  for (final (name, flip) in [
    ('classes-study/CS6_flashcards_question', false),
    ('classes-study/CS7_flashcards_answer', true),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        const FlashcardsScreen(),
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
        prepare: flip
            ? (tester) async {
                await tester.tap(
                  find.byKey(const ValueKey('flashcard-action')),
                );
                await tester.pumpAndSettle();
              }
            : null,
      );
    });
  }
}
