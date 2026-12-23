import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/flashcard_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/flashcard.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/create/application/ai_tool_controller.dart';
import 'package:classmeet/features/create/application/manual_quiz_controller.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/application/quiz_review_controller.dart';
import 'package:classmeet/features/create/presentation/screens/ai_tool_setup_screen.dart';
import 'package:classmeet/features/create/presentation/screens/flashcards_ready_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_editor_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_preview_screen.dart';
import 'package:classmeet/features/create/presentation/screens/manual_quiz_saved_screen.dart';
import 'package:classmeet/features/create/presentation/screens/not_enough_talons_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_review_screen.dart';
import 'package:classmeet/features/create/presentation/screens/visual_summary_ready_screen.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The manual quiz as CP1 writes it.
class _DesignQuiz extends ManualQuizController {
  _DesignQuiz(super.quizId);

  @override
  Future<ManualQuizState> build() async => const ManualQuizState(
    title: 'Computer Basics Practice',
    questions: [
      ManualQuestion(
        prompt: 'Which device is used to enter text?',
        answer: 'Keyboard',
        wrongChoices: ['Monitor', 'Printer', 'Speaker'],
      ),
    ],
  );
}

void main() {
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    manualQuizControllerProvider.overrideWith2(_DesignQuiz.new),
    flashcardsReadyProvider.overrideWith(
      (ref, id) async => (
        deck: FlashcardDeck(
          id: id,
          title: 'Computer Basics Flashcards',
          topic: 'Computer Basics',
          cards: sampleGeneratedCards,
        ),
        material: StudyMaterial(
          id: id,
          classId: 'ite13',
          title: 'Computer Basics Flashcards',
          week: 1,
          kind: MaterialKind.flashcards,
          source: MaterialSource.text,
          createdAt: DateTime(2026, 11, 24),
        ),
      ),
    ),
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
    (
      'creation-practice/CP4_create_flashcards',
      const AiToolSetupScreen(
        tool: CreateTool.flashcards,
        copy: AiToolCopy.flashcards,
      ),
    ),
    (
      'creation-practice/CP5_flashcards_ready_your_deck_is_ready',
      const FlashcardsReadyScreen(deckId: 'generated-flashcards-1'),
    ),
    (
      'creation-practice/CP6_create_visual_summary_create_a_visual_summary',
      const AiToolSetupScreen(
        tool: CreateTool.visualSummaries,
        copy: AiToolCopy.visualSummary,
      ),
    ),
    (
      'creation-practice/CP7_visual_summary_ready_input_process_output',
      const VisualSummaryReadyScreen(materialId: 'week-1'),
    ),
    (
      'creation-practice/CP8_step_by_step_explanation_explain_a_topic',
      const AiToolSetupScreen(
        tool: CreateTool.stepByStep,
        copy: AiToolCopy.stepByStep,
      ),
    ),
    (
      'creation-practice/CP9_create_reading_summary_summarize_a_reading',
      const AiToolSetupScreen(
        tool: CreateTool.readingSummaries,
        copy: AiToolCopy.readingSummary,
      ),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(tester, name, page, overrides: overrides);
    });
  }

  testWidgets('CP11 not enough Talons', (tester) async {
    await renderScreen(
      tester,
      'creation-practice/CP11_not_enough_talons_you_re_short_on_credits',
      const NotEnoughTalonsScreen(tool: CreateTool.quizzes),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        walletProvider.overrideWith((ref) async => const Wallet()),
      ],
    );
  });

  testWidgets('PP5 review generated questions', (tester) async {
    // The design's cards, its source line as the label; PP5's Enumeration
    // card has no format in the app (INC-83).
    const questions = [
      Question(
        id: 'q1',
        prompt: 'Which part of the computer processes instructions?',
        correctIndex: 0,
        sourceLabel: 'page 2',
      ),
      Question(
        id: 'q2',
        prompt: 'The physical parts of a computer are called ____.',
        type: QuestionType.identification,
        correctIndex: 0,
        sourceLabel: 'page 2',
      ),
      Question(
        id: 'q3',
        prompt: 'RAM keeps data after the computer is turned off.',
        type: QuestionType.trueOrFalse,
        correctIndex: 1,
        sourceLabel: 'page 2',
      ),
    ];
    await renderScreen(
      tester,
      'bf-profile-play/PP5_review_generated_questions',
      const QuizReviewScreen(quizId: 'generated-1'),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        quizReviewProvider.overrideWith(
          (ref, id) async => (
            quiz: Quiz(
              id: id,
              title: 'Week 1: Computer Basics Quiz',
              classCode: 'ITE13',
              questionCount: questions.length,
              difficulty: Difficulty.mixed,
            ),
            questions: questions,
          ),
        ),
      ],
    );
  });
}
