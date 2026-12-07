import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/manual_quiz_controller.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_editor_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_preview_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_saved_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The manual quiz as CP1 writes it.
class _DesignQuiz extends ManualQuizController {
  @override
  ManualQuizState build() => const ManualQuizState(
    title: 'Computer Basics Practice',
    prompt: 'Which device is used to enter text?',
    correctAnswer: 'Keyboard',
    otherOptionsText: 'Monitor · Printer · Speaker',
  );
}

void main() {
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    manualQuizControllerProvider.overrideWith(_DesignQuiz.new),
    createdQuizProvider.overrideWith(
      (ref, id) async => Quiz(
        id: id,
        title: 'Computer Basics Practice',
        classCode: '',
        questionCount: 1,
        difficulty: Difficulty.mixed,
        isManual: true,
      ),
    ),
  ];

  for (final (name, page) in <(String, Widget)>[
    (
      'creation-practice/CP1_manual_quiz_editor_new_manual_quiz',
      const ManualQuizEditorScreen(),
    ),
    (
      'creation-practice/CP2_preview_manual_quiz_computer_basics_practice',
      const ManualQuizPreviewScreen(),
    ),
    (
      'creation-practice/CP3_manual_quiz_saved_quiz_saved',
      const ManualQuizSavedScreen(quizId: 'manual-1'),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(tester, name, page, overrides: overrides);
    });
  }
}
