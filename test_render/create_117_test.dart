import 'dart:async';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/flashcard.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/create_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/application/quiz_draft_controller.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_generating_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Stays at the frame's stage: reading, with the bar at 4 of 5; or, with
/// [fails], breaks off ("Generation interrupted", CP10).
class _Reading implements CreateRepository {
  _Reading({this.fails = false});

  final bool fails;

  @override
  Future<List<Draft>> fetchDrafts() async => const [];

  @override
  Future<Quiz> saveManualQuiz(ManualQuizDraft draft) =>
      throw UnimplementedError();

  @override
  Future<Quiz> updateManualQuiz(String quizId, ManualQuizDraft draft) =>
      throw UnimplementedError();

  @override
  Future<void> discardQuiz(String quizId) => throw UnimplementedError();

  @override
  Future<FlashcardDeck> generateFlashcards({
    required String sourceMaterialId,
  }) => throw UnimplementedError();

  @override
  Future<void> generateStudyAid(
    CreateTool tool, {
    required String sourceMaterialId,
  }) => throw UnimplementedError();

  @override
  Stream<GenerationJob> generateQuiz(QuizSetup setup) async* {
    if (fails) throw const RepositoryException('offline');
    yield const GenerationJob(id: 'job', done: 80, total: 100);
    await Completer<void>().future; // and stays there
  }
}

void main() {
  testWidgets('117 quiz generating', (tester) async {
    await renderScreen(
      tester,
      'create/117_quiz_generating',
      const QuizGeneratingScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        createRepositoryProvider.overrideWithValue(_Reading()),
        // The frame makes a quiz of Week 2 (INC-5).
        quizDraftProvider.overrideWith(_WeekTwo.new),
      ],
      settle: false, // the loader spins
      fullPage: true,
    );
  });

  testWidgets('CP10 generation interrupted', (tester) async {
    await renderScreen(
      tester,
      'creation-practice/CP10_generation_interrupted_couldn_t_generate_your_quiz',
      const QuizGeneratingScreen(),
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        createRepositoryProvider.overrideWithValue(_Reading(fails: true)),
        quizDraftProvider.overrideWith(_WeekTwo.new),
      ],
    );
  });
}

class _WeekTwo extends QuizDraftController {
  @override
  QuizDraft build() =>
      const QuizDraft(setup: QuizSetup(sourceMaterialId: 'week-2'));
}
