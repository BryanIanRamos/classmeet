import '../models/create.dart';
import '../models/flashcard.dart';
import '../models/material.dart';
import '../models/quiz.dart';
import '../repositories/create_repository.dart';
import '../repositories/repository_exception.dart';
import '../repositories/wallet_repository.dart';
import 'fake_config.dart';
import 'fake_flashcard_repository.dart';
import 'fake_material_repository.dart';
import 'fake_me.dart';
import 'fake_quiz_repository.dart';
import 'samples/create_samples.dart';
import 'samples/flashcard_samples.dart';

/// [CreateRepository] with a staged fake generation. The new quiz joins the
/// [FakeQuizRepository] and draws its questions from its source's pool
/// ([questionPoolFor]: Week 2 has its own, the rest use Week 1's). A new
/// deck joins the [FakeFlashcardRepository] and, as a material, the
/// [FakeMaterialRepository] (fresh ones unless given).
class FakeCreateRepository implements CreateRepository {
  FakeCreateRepository(
    this._config, {
    required this._quizzes,
    required this._wallet,
    FakeMaterialRepository? materials,
    FakeFlashcardRepository? flashcards,
    DateTime Function()? clock,
    MeOf? me,
  }) : _clock = clock ?? DateTime.now,
       _meOf = me ?? sampleMe,
       _materials =
           materials ?? FakeMaterialRepository(_config, clock: clock, me: me),
       _flashcards = flashcards ?? FakeFlashcardRepository(_config);

  final FakeConfig _config;

  /// The signed-in student, read on each call (D-46).
  final MeOf _meOf;
  final FakeQuizRepository _quizzes;
  final WalletRepository _wallet;
  final FakeMaterialRepository _materials;
  final FakeFlashcardRepository _flashcards;
  final DateTime Function() _clock;
  var _nextJob = 1;
  var _nextQuiz = 1;
  var _nextManual = 1;
  var _nextDeck = 1;

  @override
  Future<List<Draft>> fetchDrafts() =>
      _config.answerList('fetchDrafts', () => List.of(sampleDrafts));

  /// Progress is reported out of 100: 0, 25, 50, 75 and 100 per cent.
  static const _progressTotal = 100;

  Future<void> _pause() async {
    final delay = _config.latency;
    if (delay != null && delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
  }

  @override
  Stream<GenerationJob> generateQuiz(QuizSetup setup) async* {
    if (_config.scenario == FakeScenario.error) {
      await _pause();
      throw const RepositoryException(
        'generateQuiz failed (FAKE_SCENARIO=error)',
      );
    }
    await _pause();
    // Throws (and so ends the stream with an error) when talons run out.
    await _wallet.spendTalons(
      CreateTool.quizzes.talonCost!,
      reason: 'Generate quiz',
    );

    final jobId = 'job-${_nextJob++}';
    GenerationJob job(GenerationStage stage, int step, {String? quizId}) =>
        GenerationJob(
          id: jobId,
          setup: setup,
          quizId: quizId,
          stage: stage,
          done: step * _progressTotal ~/ 4,
          total: _progressTotal,
        );

    yield job(GenerationStage.reading, 0);
    await _pause();
    yield job(GenerationStage.creating, 1);
    await _pause();
    yield job(GenerationStage.checking, 2);
    await _pause();
    yield job(GenerationStage.saving, 3);
    await _pause();

    final quizId = 'generated-${_nextQuiz++}';
    final pool = questionPoolFor(setup.sourceMaterialId);
    final questions = [
      for (var i = 0; i < setup.questionCount; i++)
        pool[i % pool.length].copyWith(id: '$quizId-q${i + 1}'),
    ];
    final title = setup.title.trim();
    _quizzes.addQuiz(
      Quiz(
        id: quizId,
        title: title.isEmpty ? sampleGeneratedTitle : title,
        classCode: sampleGeneratedClassCode,
        questionCount: questions.length,
        difficulty: setup.difficulty,
        types: setup.questionTypes,
        isAiGenerated: true,
      ),
      questions,
    );
    yield job(GenerationStage.done, 4, quizId: quizId);
  }

  /// The quiz leaves the [FakeQuizRepository]; an unknown id is ignored.
  @override
  Future<void> discardQuiz(String quizId) =>
      _config.answer('discardQuiz', () => _quizzes.removeQuiz(quizId));

  /// The quiz joins the [FakeQuizRepository] with its questions, as
  /// "Manual quiz · N questions" (no class).
  @override
  Future<Quiz> saveManualQuiz(ManualQuizDraft draft) =>
      _config.answer('saveManualQuiz', () {
        final quiz = _manualQuiz('manual-${_nextManual++}', draft);
        _quizzes.addQuiz(quiz, draft.toQuestions(quiz.id));
        return quiz;
      });

  /// The quiz and its questions are replaced in place; its best score
  /// stays. A quiz made another way (AI, a class quiz the student made)
  /// keeps its class, difficulty and kind (GAP-57).
  @override
  Future<Quiz> updateManualQuiz(String quizId, ManualQuizDraft draft) =>
      _config.answer('updateManualQuiz', () {
        final old = _quizzes.findListed(quizId);
        if (old == null) {
          throw RepositoryException('No quiz "$quizId"');
        }
        final quiz = old.isManual
            ? _manualQuiz(quizId, draft).copyWith(bestPercent: old.bestPercent)
            : old.copyWith(
                title: draft.title.trim(),
                questionCount: draft.questions.length,
                types: draft.types,
              );
        _quizzes.replaceQuiz(quiz, draft.toQuestions(quizId));
        return quiz;
      });

  static Quiz _manualQuiz(String quizId, ManualQuizDraft draft) => Quiz(
    id: quizId,
    title: draft.title.trim(),
    classCode: '',
    questionCount: draft.questions.length,
    difficulty: Difficulty.mixed,
    types: draft.types,
    isManual: true,
  );

  /// Ten cards on the source's key terms ([sampleGeneratedCards]), as
  /// "<source title> Flashcards" in the source's class and week. An unknown
  /// source, or the error scenario, fails before any Talon is spent.
  @override
  Future<FlashcardDeck> generateFlashcards({
    required String sourceMaterialId,
  }) async {
    final source = await _materials.fetchMaterial(sourceMaterialId);
    await _wallet.spendTalons(
      CreateTool.flashcards.talonCost!,
      reason: 'Generate flashcards',
    );
    await _pause();
    final deckId = 'generated-flashcards-${_nextDeck++}';
    final deck = FlashcardDeck(
      id: deckId,
      title: '${source.title} Flashcards',
      topic: source.title,
      cards: [
        for (final card in sampleGeneratedCards)
          card.copyWith(id: '$deckId-${card.id}'),
      ],
    );
    _flashcards.addDeck(deck);
    _materials.addMaterial(
      StudyMaterial(
        id: deckId,
        classId: source.classId,
        title: deck.title,
        week: source.week,
        kind: MaterialKind.flashcards,
        source: MaterialSource.text,
        pagesOrSlides: deck.cards.length,
        createdBy: _meOf().username, // the signed-in user (D-19, D-46)
        createdAt: _clock(),
      ),
    );
    return deck;
  }

  /// Checks the source, then spends the tool's cost; the reader already
  /// holds every reviewer's aids, so nothing new is stored. An unknown
  /// source, or the error scenario, fails before any Talon is spent.
  @override
  Future<void> generateStudyAid(
    CreateTool tool, {
    required String sourceMaterialId,
  }) async {
    await _materials.fetchMaterial(sourceMaterialId);
    if (tool.talonCost case final cost?) {
      await _wallet.spendTalons(cost, reason: studyAidReason(tool));
    }
    await _pause();
  }

  /// What the Talon history says for a study aid ("Generate visual
  /// summary").
  static String studyAidReason(CreateTool tool) => switch (tool) {
    CreateTool.visualSummaries => 'Generate visual summary',
    CreateTool.stepByStep => 'Generate explanation',
    CreateTool.readingSummaries => 'Generate reading summary',
    _ => 'Generate ${tool.label.toLowerCase()}',
  };
}
