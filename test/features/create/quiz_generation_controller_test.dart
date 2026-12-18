import 'dart:async';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/flashcard.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/create_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/application/quiz_generation_controller.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A create repository whose generations the test drives by hand.
class _Create implements CreateRepository {
  final runs = <StreamController<GenerationJob>>[];
  final setups = <QuizSetup>[];
  bool throws = false;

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
    if (throws) throw const RepositoryException('generateQuiz');
    setups.add(setup);
    final run = StreamController<GenerationJob>();
    runs.add(run);
    return run.stream;
  }
}

const _setup = QuizSetup(sourceMaterialId: 'week-1', title: 'Quiz');

GenerationJob _job(GenerationStage stage, int done, {String? quizId}) =>
    GenerationJob(
      id: 'job',
      stage: stage,
      done: done,
      total: 100,
      quizId: quizId,
    );

void main() {
  late _Create create;
  late ProviderContainer c;
  late ProviderSubscription<QuizGenerationState> sub;

  setUp(() {
    create = _Create();
    c = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        createRepositoryProvider.overrideWithValue(create),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    sub = c.listen(quizGenerationProvider, (_, _) {});
  });

  QuizGenerationState state() => c.read(quizGenerationProvider);
  void start() => c.read(quizGenerationProvider.notifier).start(_setup);

  test('follows the stages to the new quiz', () async {
    expect(state().running, isFalse);
    start();
    expect(state().running, isTrue);
    expect(state().stage, GenerationStage.reading);

    create.runs.single.add(_job(GenerationStage.creating, 25));
    await pumpEventQueue();
    expect(state().stage, GenerationStage.creating);
    expect(state().job!.fraction, 0.25);
    expect(state().quizId, isNull);

    create.runs.single.add(_job(GenerationStage.done, 100, quizId: 'new'));
    unawaited(create.runs.single.close());
    await pumpEventQueue();
    expect(state().running, isFalse);
    expect(state().failed, isFalse, reason: 'the close after it is no failure');
    expect(state().quizId, 'new');
  });

  test('a second start while one runs does nothing', () async {
    start();
    start();
    expect(create.runs, hasLength(1));
  });

  test('an error, a failed report and an early end all fail it', () async {
    start();
    create.runs.last.addError(const RepositoryException('x'));
    await pumpEventQueue();
    expect(state().failed, isTrue);
    expect(state().running, isFalse);

    start();
    expect(state().failed, isFalse, reason: 'a retry starts clean');
    create.runs.last.add(_job(GenerationStage.failed, 25));
    await pumpEventQueue();
    expect(state().failed, isTrue);

    start();
    create.runs.last.add(_job(GenerationStage.creating, 25));
    unawaited(create.runs.last.close());
    await pumpEventQueue();
    expect(state().failed, isTrue);
    expect(state().quizId, isNull);

    create.throws = true;
    start();
    expect(state().failed, isTrue);
    expect(create.runs, hasLength(3));
  });

  test('a late end of an old run does not fail the retry', () async {
    start();
    create.runs.first.add(_job(GenerationStage.failed, 0));
    await pumpEventQueue();
    start();
    unawaited(create.runs.first.close());
    await pumpEventQueue();
    expect(state().running, isTrue);
    expect(state().failed, isFalse);
  });

  test('leaving lets it finish; the wallet is read again', () async {
    final wallet = c.listen(walletProvider, (_, _) {});
    await c.read(walletProvider.future);
    var refreshes = 0;
    c.listen(walletProvider, (_, _) => refreshes++);
    start();
    sub.close();
    await pumpEventQueue();
    expect(c.read(quizGenerationProvider.exists), isTrue);

    create.runs.single.add(_job(GenerationStage.done, 100, quizId: 'new'));
    await pumpEventQueue();
    expect(refreshes, greaterThan(0));
    expect(c.read(quizGenerationProvider.exists), isFalse);
    wallet.close();
  });

  test('the fake makes a quiz and spends the talons', () async {
    final fake = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
    );
    addTearDown(fake.dispose);
    fake.listen(quizGenerationProvider, (_, _) {});
    fake.read(quizGenerationProvider.notifier).start(_setup);
    await pumpEventQueue();
    final quizId = fake.read(quizGenerationProvider).quizId;
    expect(quizId, isNotNull);
    final quiz = await fake.read(quizRepositoryProvider).fetchQuiz(quizId!);
    expect(quiz.title, 'Quiz');
    expect((await fake.read(walletProvider.future)).talons, 22);
  });
}
