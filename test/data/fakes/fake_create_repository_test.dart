import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_create_repository.dart';
import 'package:classmeet/data/fakes/fake_flashcard_repository.dart';
import 'package:classmeet/data/fakes/fake_material_repository.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/streak.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/models/wallet_offers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/data/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

/// Wallet double that records spending and can refuse it.
class _WalletDouble implements WalletRepository {
  _WalletDouble({this.fails = false});

  final bool fails;
  final spent = <(int, String)>[];

  @override
  Future<Wallet> spendTalons(int amount, {required String reason}) async {
    if (fails) throw const RepositoryException('Not enough talons');
    spent.add((amount, reason));
    return const Wallet(talons: 22);
  }

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) => throw UnimplementedError();

  @override
  Future<Wallet> fetchWallet() => throw UnimplementedError();

  @override
  Future<Streak> fetchStreak() => throw UnimplementedError();

  @override
  Future<List<TalonEntry>> fetchTalonHistory() => throw UnimplementedError();

  @override
  Future<WalletOffers> fetchWalletOffers() => throw UnimplementedError();
}

void main() {
  late FakeQuizRepository quizzes;
  late _WalletDouble wallet;
  late FakeCreateRepository repo;

  setUp(() {
    quizzes = FakeQuizRepository(FakeConfig.instant);
    wallet = _WalletDouble();
    repo = FakeCreateRepository(
      FakeConfig.instant,
      quizzes: quizzes,
      wallet: wallet,
    );
  });

  test('the draft matches 121', () async {
    final drafts = await repo.fetchDrafts();
    expect(drafts, hasLength(1));
    expect(drafts.single.title, 'Intro to Computing Quiz');
    expect(drafts.single.tool, CreateTool.manualQuiz);
  });

  test('generateQuiz emits the stages in order and ends in done', () async {
    final jobs = await repo
        .generateQuiz(const QuizSetup(title: 'Week 1: Computer Basics Quiz'))
        .toList();
    expect(jobs.map((j) => j.stage), [
      GenerationStage.reading,
      GenerationStage.creating,
      GenerationStage.checking,
      GenerationStage.saving,
      GenerationStage.done,
    ]);
    expect(jobs.map((j) => j.fraction), [0, 0.25, 0.5, 0.75, 1]);
    expect(jobs.map((j) => j.id).toSet(), hasLength(1));
    expect(jobs.take(4).every((j) => j.quizId == null), isTrue);

    expect(wallet.spent.single.$1, 2);

    final id = jobs.last.quizId!;
    final quiz = await quizzes.fetchQuiz(id);
    expect(quiz.title, 'Week 1: Computer Basics Quiz');
    expect(quiz.questionCount, 10);
    expect(quiz.isAiGenerated, isTrue);
    expect(quiz.difficulty, Difficulty.mixed);
    expect((await quizzes.fetchQuizzes()).first.id, id);
    final qs = await quizzes.fetchQuestions(id);
    expect(qs, hasLength(10));
    expect(qs.first.prompt, startsWith('Which part of the computer'));
  });

  test('question count beyond the pool repeats it with unique ids', () async {
    final jobs = await repo
        .generateQuiz(const QuizSetup(questionCount: 20, title: ' '))
        .toList();
    final id = jobs.last.quizId!;
    final qs = await quizzes.fetchQuestions(id);
    expect(qs, hasLength(20));
    expect(qs.map((q) => q.id).toSet(), hasLength(20));
    expect(qs[12].prompt, qs[0].prompt);
    expect((await quizzes.fetchQuiz(id)).title, 'Week 1: Computer Basics Quiz');
  });

  test('a Week 2 source draws the Number Systems pool', () async {
    final jobs = await repo
        .generateQuiz(
          const QuizSetup(sourceMaterialId: 'week-2', questionCount: 11),
        )
        .toList();
    final qs = await quizzes.fetchQuestions(jobs.last.quizId!);
    expect(qs, hasLength(11));
    expect(qs.map((q) => q.id).toSet(), hasLength(11));
    expect(
      qs.first.prompt,
      'What is the decimal value of the binary number 1010?',
    );
    expect(qs.every((q) => q.sourceLabel == 'Week 2 · Number Systems'), isTrue);
    // RQ5's fill in the blank comes after the 10 multiple-choice questions.
    final blank = qs.last;
    expect(blank.type, QuestionType.fillInTheBlanks);
    expect(blank.prompt, 'Binary uses the digits 0 and ____.');
    expect(blank.options, ['1']);
  });

  test('two generations get different quiz ids', () async {
    final a = (await repo.generateQuiz(const QuizSetup()).toList()).last;
    final b = (await repo.generateQuiz(const QuizSetup()).toList()).last;
    expect(a.quizId, isNot(b.quizId));
    expect(wallet.spent, hasLength(2));
  });

  test('a wallet that refuses makes the stream emit the error', () async {
    final failing = FakeCreateRepository(
      FakeConfig.instant,
      quizzes: quizzes,
      wallet: _WalletDouble(fails: true),
    );
    await expectLater(
      failing.generateQuiz(const QuizSetup()),
      emitsInOrder([emitsError(isA<RepositoryException>()), emitsDone]),
    );
    expect(await quizzes.fetchQuizzes(), hasLength(sampleQuizzes.length));
  });

  test('respects the latency between stages', () async {
    final slow = FakeCreateRepository(
      const FakeConfig(latency: Duration(milliseconds: 20)),
      quizzes: quizzes,
      wallet: wallet,
    );
    final watch = Stopwatch()..start();
    await slow.generateQuiz(const QuizSetup()).toList();
    // One initial wait and four between stages.
    expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(90));
  });

  test('empty scenario has no drafts but still generates', () async {
    final r = FakeCreateRepository(_empty, quizzes: quizzes, wallet: wallet);
    expect(await r.fetchDrafts(), isEmpty);
    expect(
      (await r.generateQuiz(const QuizSetup()).toList()).last.stage,
      GenerationStage.done,
    );
  });

  test('error scenario throws and the stream emits the error', () async {
    final r = FakeCreateRepository(_error, quizzes: quizzes, wallet: wallet);
    await expectLater(r.fetchDrafts(), throwsA(isA<RepositoryException>()));
    await expectLater(
      r.generateQuiz(const QuizSetup()),
      emitsInOrder([emitsError(isA<RepositoryException>()), emitsDone]),
    );
    expect(wallet.spent, isEmpty);
    expect(await quizzes.fetchQuizzes(), hasLength(sampleQuizzes.length));
  });

  group('discardQuiz', () {
    test('drops a generated quiz and its questions, keeps the rest', () async {
      final quizId =
          (await repo.generateQuiz(const QuizSetup()).toList()).last.quizId!;
      expect((await quizzes.fetchQuizzes()).first.id, quizId);
      await repo.discardQuiz(quizId);
      final left = await quizzes.fetchQuizzes();
      expect(left, hasLength(sampleQuizzes.length));
      expect(left.map((q) => q.id), isNot(contains(quizId)));
      expect(wallet.spent, hasLength(1), reason: 'not refunded');
    });

    test('an unknown id changes nothing', () async {
      await repo.discardQuiz('nope');
      expect(await quizzes.fetchQuizzes(), hasLength(sampleQuizzes.length));
    });

    test('the error scenario throws and keeps the quiz', () async {
      final quizId =
          (await repo.generateQuiz(const QuizSetup()).toList()).last.quizId!;
      final r = FakeCreateRepository(_error, quizzes: quizzes, wallet: wallet);
      await expectLater(
        r.discardQuiz(quizId),
        throwsA(isA<RepositoryException>()),
      );
      expect((await quizzes.fetchQuizzes()).first.id, quizId);
    });
  });

  group('saveManualQuiz', () {
    const draft = ManualQuizDraft(
      title: ' Computer Basics Practice ',
      questions: [
        ManualQuestion(
          prompt: 'Which device is used to enter text? ',
          answer: 'Keyboard',
          wrongChoices: ['Monitor', 'Printer', 'Speaker'],
        ),
        ManualQuestion(
          type: QuestionType.trueOrFalse,
          prompt: 'RAM keeps data when the power is off.',
          isTrue: false,
        ),
        ManualQuestion(
          type: QuestionType.identification,
          prompt: 'The brain of the computer',
          answer: 'CPU',
          explanation: 'It runs the instructions.',
        ),
      ],
    );

    test('adds a free quiz with every question at the top', () async {
      final quiz = await repo.saveManualQuiz(draft);
      expect(quiz.id, 'manual-1');
      expect(quiz.title, 'Computer Basics Practice');
      expect((quiz.classCode, quiz.questionCount), ('', 3));
      expect(quiz.isManual, isTrue);
      expect(quiz.isAiGenerated, isFalse);
      expect(quiz.types, {
        QuestionType.multipleChoice,
        QuestionType.trueOrFalse,
        QuestionType.identification,
      });
      expect(wallet.spent, isEmpty);

      expect((await quizzes.fetchQuizzes()).first.id, quiz.id);
      expect((await quizzes.fetchQuiz(quiz.id)).title, quiz.title);
      final questions = await quizzes.fetchQuestions(quiz.id);
      expect(
        [for (final q in questions) q.id],
        ['manual-1-q1', 'manual-1-q2', 'manual-1-q3'],
      );
      expect(questions.first.prompt, 'Which device is used to enter text?');
      expect(questions.first.options, [
        'Monitor',
        'Printer',
        'Keyboard',
        'Speaker',
      ]);
      expect(questions.first.correctIndex, 2);
      expect(questions[1].options, ['True', 'False']);
      expect(questions[1].correctIndex, 1);
      expect(questions[2].type, QuestionType.identification);
      expect(questions[2].explanation, 'It runs the instructions.');

      expect((await repo.saveManualQuiz(draft)).id, 'manual-2');
    });

    test('the error scenario saves nothing', () async {
      final r = FakeCreateRepository(_error, quizzes: quizzes, wallet: wallet);
      await expectLater(
        r.saveManualQuiz(draft),
        throwsA(isA<RepositoryException>()),
      );
      expect(await quizzes.fetchQuizzes(), hasLength(sampleQuizzes.length));
    });
  });

  group('updateManualQuiz', () {
    const first = ManualQuizDraft(
      title: 'Practice',
      questions: [
        ManualQuestion(prompt: 'P', answer: 'A', wrongChoices: ['B']),
      ],
    );

    test('replaces the quiz in its place, keeping its best score', () async {
      final saved = await repo.saveManualQuiz(first);
      await repo.saveManualQuiz(first.copyWith(title: 'Newer'));
      quizzes.replaceQuiz(saved.copyWith(bestPercent: 80), const []);

      final updated = await repo.updateManualQuiz(
        saved.id,
        first.copyWith(
          title: ' Practice 2 ',
          questions: [
            ...first.questions,
            const ManualQuestion(type: QuestionType.trueOrFalse, prompt: 'S'),
          ],
        ),
      );
      expect(updated.id, saved.id);
      expect(updated.title, 'Practice 2');
      expect((updated.questionCount, updated.bestPercent), (2, 80));
      expect(updated.isManual, isTrue);

      final list = await quizzes.fetchQuizzes();
      expect([list[0].title, list[1].title], ['Newer', 'Practice 2']);
      expect(await quizzes.fetchQuestions(saved.id), hasLength(2));
    });

    test('a quiz made another way keeps its class and kind', () async {
      final before = (await quizzes.fetchQuizzes()).firstWhere(
        (q) => q.id == sampleQuizId,
      );
      final updated = await repo.updateManualQuiz(sampleQuizId, first);
      expect(updated.title, 'Practice');
      expect(updated.questionCount, 1);
      expect(updated.isManual, isFalse);
      expect(updated.classCode, before.classCode);
      expect(updated.difficulty, before.difficulty);
      expect(await quizzes.fetchQuestions(sampleQuizId), hasLength(1));
    });

    test('refuses an unknown quiz', () async {
      await expectLater(
        repo.updateManualQuiz('nope', first),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  group('generateFlashcards', () {
    late FakeMaterialRepository materials;
    late FakeFlashcardRepository flashcards;
    late FakeCreateRepository create;
    final now = DateTime(2026, 11, 24, 19, 30);

    setUp(() {
      materials = FakeMaterialRepository(FakeConfig.instant, clock: () => now);
      flashcards = FakeFlashcardRepository(FakeConfig.instant);
      create = FakeCreateRepository(
        FakeConfig.instant,
        quizzes: quizzes,
        wallet: wallet,
        materials: materials,
        flashcards: flashcards,
        clock: () => now,
      );
    });

    test('ten cards from the source, CPU and RAM first (CP5)', () async {
      final deck = await create.generateFlashcards(sourceMaterialId: 'week-1');
      expect(deck.id, 'generated-flashcards-1');
      expect(deck.title, 'Computer Basics Flashcards');
      expect(deck.topic, 'Computer Basics');
      expect(deck.cards, hasLength(10));
      expect(deck.cards.take(2).map((c) => (c.question, c.answer)), [
        ('CPU', 'The processor that executes instructions.'),
        ('RAM', 'Temporary memory for data in use.'),
      ]);
      expect(deck.cards.first.id, 'generated-flashcards-1-cpu');
      expect(wallet.spent, [(1, 'Generate flashcards')]);
      expect(
        (await create.generateFlashcards(sourceMaterialId: 'week-1')).id,
        'generated-flashcards-2',
      );
    });

    test('the deck leads the decks and joins the materials', () async {
      final deck = await create.generateFlashcards(sourceMaterialId: 'week-1');
      expect((await flashcards.fetchDecks()).first.id, deck.id);
      expect((await flashcards.fetchDeck(deck.id)).cards, deck.cards);
      final material = await materials.fetchMaterial(deck.id);
      expect(material.title, 'Computer Basics Flashcards');
      expect((material.classId, material.week), ('ite13', 1));
      expect(material.kind, MaterialKind.flashcards);
      expect(material.pagesOrSlides, 10);
      expect(material.createdAt, now);
    });

    test('an unknown source or a refused wallet makes nothing', () async {
      await expectLater(
        create.generateFlashcards(sourceMaterialId: 'nope'),
        throwsA(isA<RepositoryException>()),
      );
      expect(wallet.spent, isEmpty);
      final broke = FakeCreateRepository(
        FakeConfig.instant,
        quizzes: quizzes,
        wallet: _WalletDouble(fails: true),
        materials: materials,
        flashcards: flashcards,
      );
      await expectLater(
        broke.generateFlashcards(sourceMaterialId: 'week-1'),
        throwsA(isA<RepositoryException>()),
      );
      expect(await flashcards.fetchDecks(), hasLength(2));
    });

    test('the error scenario spends nothing', () async {
      final r = FakeCreateRepository(_error, quizzes: quizzes, wallet: wallet);
      await expectLater(
        r.generateFlashcards(sourceMaterialId: 'week-1'),
        throwsA(isA<RepositoryException>()),
      );
      expect(wallet.spent, isEmpty);
    });
  });

  group('generateStudyAid', () {
    test("spends each tool's cost; the reading summary is free", () async {
      await repo.generateStudyAid(
        CreateTool.visualSummaries,
        sourceMaterialId: 'week-1',
      );
      await repo.generateStudyAid(
        CreateTool.stepByStep,
        sourceMaterialId: 'week-1',
      );
      await repo.generateStudyAid(
        CreateTool.readingSummaries,
        sourceMaterialId: 'week-1',
      );
      expect(wallet.spent, [
        (1, 'Generate visual summary'),
        (1, 'Generate explanation'),
      ]);
      expect(
        FakeCreateRepository.studyAidReason(CreateTool.readingSummaries),
        'Generate reading summary',
      );
    });

    test('an unknown source or the error scenario spends nothing', () async {
      await expectLater(
        repo.generateStudyAid(
          CreateTool.visualSummaries,
          sourceMaterialId: 'nope',
        ),
        throwsA(isA<RepositoryException>()),
      );
      final r = FakeCreateRepository(_error, quizzes: quizzes, wallet: wallet);
      await expectLater(
        r.generateStudyAid(CreateTool.stepByStep, sourceMaterialId: 'week-1'),
        throwsA(isA<RepositoryException>()),
      );
      expect(wallet.spent, isEmpty);
    });
  });
}
