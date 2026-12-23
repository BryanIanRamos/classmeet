import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/flashcard.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/create_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_customize_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_generating_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_preview_screen.dart';
import 'package:classmeet/features/create/presentation/screens/quiz_review_screen.dart';
import 'package:classmeet/features/create/presentation/widgets/generation_interrupted_page.dart';
import 'package:classmeet/features/create/presentation/widgets/quiz_generation_card.dart';
import 'package:classmeet/features/create/presentation/widgets/quiz_generation_steps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_wizard_helpers.dart';

/// Generations the test drives by hand.
class _Create implements CreateRepository {
  final runs = <StreamController<GenerationJob>>[];
  final setups = <QuizSetup>[];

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
  Stream<GenerationJob> generateQuiz(QuizSetup setup) {
    setups.add(setup);
    final run = StreamController<GenerationJob>();
    runs.add(run);
    return run.stream;
  }
}

GenerationJob _job(GenerationStage stage, int done, {String? quizId}) =>
    GenerationJob(
      id: 'job',
      stage: stage,
      done: done,
      total: 100,
      quizId: quizId,
    );

/// Opens 117 on top of the preview (itself over step 2 with [withSetup]).
/// The loader spins, so nothing settles.
Future<_Create> _open(
  WidgetTester tester, {
  FakeConfig config = FakeConfig.instant,
  Size size = const Size(428, 926),
  bool withSetup = false,
}) async {
  final create = _Create();
  await pumpWizard(
    tester,
    withSetup ? Routes.quizCustomize : Routes.quizPreview,
    config: config,
    size: size,
    overrides: [createRepositoryProvider.overrideWithValue(create)],
  );
  if (withSetup) {
    router(tester).push(Routes.quizPreview).ignore();
    await tester.pumpAndSettle();
  }
  unawaited(router(tester).push(Routes.quizGenerating));
  await _flush(tester);
  return create;
}

Future<void> _flush(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

QuizStepStatus _status(WidgetTester tester, GenerationStage step) => tester
    .widget<QuizGenerationSteps>(find.byType(QuizGenerationSteps))
    .statusOf(step);

void main() {
  group('QuizGeneratingScreen (117)', () {
    testWidgets('starts the draft once and shows the stages', (tester) async {
      final create = await _open(tester);
      expect(create.setups, hasLength(1));
      expect(create.setups.single.sourceMaterialId, 'week-1');
      expect(create.setups.single.title, 'Week 1: Computer Basics Quiz');

      expect(find.text('Making learning easier...'), findsOneWidget);
      expect(find.text('Week 1: Computer Basics'), findsOneWidget);
      expect(find.text('ITE13 · Introduction to Computing'), findsOneWidget);
      expect(find.text('Preparing your quiz'), findsOneWidget);
      expect(find.text('AI-generated'), findsOneWidget);
      expect(find.text('10 questions · Mixed difficulty'), findsOneWidget);
      expect(find.text('Reading your material'), findsOneWidget);
      expect(find.text('Reviewing Week 1: Computer Basics'), findsOneWidget);
      expect(find.text('In progress'), findsOneWidget);
      expect(_status(tester, GenerationStage.reading), QuizStepStatus.active);
      expect(_status(tester, GenerationStage.saving), QuizStepStatus.waiting);

      create.runs.single.add(_job(GenerationStage.checking, 50));
      await _flush(tester);
      expect(_status(tester, GenerationStage.reading), QuizStepStatus.done);
      expect(_status(tester, GenerationStage.creating), QuizStepStatus.done);
      expect(_status(tester, GenerationStage.checking), QuizStepStatus.active);
      expect(
        tester
            .widget<QuizGenerationCard>(find.byType(QuizGenerationCard))
            .progress,
        0.5,
      );
      expect(create.setups, hasLength(1), reason: 'rebuilds start nothing');
    });

    testWidgets('the quiz is made: moves on to Review questions', (
      tester,
    ) async {
      final create = await _open(tester);
      create.runs.single.add(
        _job(GenerationStage.done, 100, quizId: 'intro-computing'),
      );
      await _flush(tester);
      expect(location(tester), Routes.quizReview('intro-computing'));
      expect(find.byType(QuizReviewScreen), findsOneWidget);
      expect(find.byType(QuizGeneratingScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failure shows Generation interrupted; Try again', (
      tester,
    ) async {
      final create = await _open(tester);
      create.runs.single.addError(const RepositoryException('x'));
      await _flush(tester);
      expect(find.byType(GenerationInterruptedPage), findsOneWidget);
      expect(location(tester), Routes.quizGenerating);
      for (final text in [
        'Generation interrupted',
        'AI CREATION',
        "Couldn't generate your quiz",
        "You haven't been charged. Your source and quiz settings are still "
            'saved.',
        'Week 1: Computer Basics',
        '10 questions · Mixed difficulty',
        'Edit setup',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(QuizGenerationSteps), findsNothing);
      await tester.tap(find.text('Try again'));
      await _flush(tester);
      expect(create.setups, hasLength(2));
      expect(find.byType(GenerationInterruptedPage), findsNothing);
      expect(find.byType(QuizGenerationSteps), findsOneWidget);
    });

    testWidgets('Edit setup returns to step 2 under the preview', (
      tester,
    ) async {
      final create = await _open(tester, withSetup: true);
      create.runs.single.addError(const RepositoryException('x'));
      await _flush(tester);
      await tester.tap(find.text('Edit setup'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizCustomize);
      expect(find.byType(QuizCustomizeScreen), findsOneWidget);
      expect(find.byType(QuizPreviewScreen), findsNothing);
    });

    testWidgets('Back returns to step 2 too, the bar or the system', (
      tester,
    ) async {
      final create = await _open(tester, withSetup: true);
      create.runs.single.addError(const RepositoryException('x'));
      await _flush(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizCustomize);
    });

    testWidgets('Edit setup opens step 2 when it is not under the page', (
      tester,
    ) async {
      final create = await _open(tester);
      create.runs.single.addError(const RepositoryException('x'));
      await _flush(tester);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizCustomize);
    });

    testWidgets('leaving lets it finish and opens nothing', (tester) async {
      final create = await _open(tester);
      router(tester).pop();
      await tester.pumpAndSettle();
      create.runs.single.add(
        _job(GenerationStage.done, 100, quizId: 'intro-computing'),
      );
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizPreview);
      expect(tester.takeException(), isNull);
      expect(
        container(tester).read(quizGenerationProvider.exists),
        isFalse,
        reason: 'released once it was done',
      );
    });

    testWidgets('no reviewer to use: an error state, and nothing is made', (
      tester,
    ) async {
      final create = await _open(tester, config: emptyConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(create.setups, isEmpty);
    });

    testWidgets('reviewers that fail to load: an error state', (tester) async {
      final create = await _open(tester, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(create.setups, isEmpty);
      expect(tester.takeException(), isNull);
    });

    for (final size in wizardSizes) {
      testWidgets('no overflow at $size', (tester) async {
        final create = await _open(tester, size: size);
        expect(tester.takeException(), isNull);
        create.runs.single.addError(const RepositoryException('x'));
        await _flush(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the rows are 48 tall and 56 apart', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizGenerationSteps(
              stage: GenerationStage.reading,
              materialTitle: 'A',
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(QuizGenerationSteps)).height,
      4 * 48 + 3 * 8,
    );
    expect(
      tester.getCenter(find.text('3')).dy - tester.getCenter(find.text('2')).dy,
      56,
    );
  });
}
