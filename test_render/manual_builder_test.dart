import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/manual_quiz_controller.dart';
import 'package:classmeet/features/create/presentation/screens/manual_question_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_editor_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_preview_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// A manual quiz with a question of each type (D-41), the third one not
/// finished yet.
const _questions = [
  ManualQuestion(
    prompt: 'Which device is used to enter text?',
    answer: 'Keyboard',
    wrongChoices: ['Monitor', 'Printer', 'Speaker'],
    explanation: 'You type text with the keyboard.',
  ),
  ManualQuestion(
    type: QuestionType.trueOrFalse,
    prompt: 'RAM keeps its data when the power is off.',
    isTrue: false,
  ),
  ManualQuestion(
    type: QuestionType.identification,
    prompt: 'The part of the computer that carries out instructions',
  ),
  ManualQuestion(
    type: QuestionType.fillInTheBlanks,
    prompt: 'Binary uses the digits 0 and ____.',
    answer: '1',
  ),
];

class _MixedQuiz extends ManualQuizController {
  _MixedQuiz(super.quizId, {this.complete = false});

  final bool complete;

  @override
  Future<ManualQuizState> build() async => ManualQuizState(
    title: 'Computer Basics Practice',
    questions: [
      for (final q in _questions)
        complete && q.type == QuestionType.identification
            ? q.copyWith(answer: 'CPU')
            : q,
    ],
  );
}

/// Renders the manual quiz builder (D-41, no frame) into
/// `design/renders/manual-builder/`.
void main() {
  List<Override> overrides({bool complete = false}) => [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    manualQuizControllerProvider.overrideWith2(
      (quizId) => _MixedQuiz(quizId, complete: complete),
    ),
  ];

  for (final (name, page) in <(String, Widget)>[
    ('manual-builder/01_editor_list', const ManualQuizEditorScreen()),
    (
      'manual-builder/02_question_multiple_choice',
      const ManualQuestionScreen(number: 1),
    ),
    (
      'manual-builder/03_question_true_or_false',
      const ManualQuestionScreen(number: 2),
    ),
    (
      'manual-builder/04_question_identification_missing',
      const ManualQuestionScreen(number: 3),
    ),
    (
      'manual-builder/05_question_fill_in_the_blank',
      const ManualQuestionScreen(number: 4),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(tester, name, page, overrides: overrides());
    });
  }

  testWidgets('manual-builder/06_preview_many', (tester) async {
    await renderScreen(
      tester,
      'manual-builder/06_preview_many',
      const ManualQuizPreviewScreen(),
      overrides: overrides(complete: true),
    );
  });

  testWidgets('manual-builder/07_editor_missing', (tester) async {
    await renderScreen(
      tester,
      'manual-builder/07_editor_missing',
      const ManualQuizEditorScreen(),
      overrides: overrides(),
      prepare: (tester) async {
        await tester.tap(find.text('Save draft'));
        await tester.pumpAndSettle();
      },
    );
  });
}
