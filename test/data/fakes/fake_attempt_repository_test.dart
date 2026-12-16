import 'package:classmeet/data/fakes/fake_attempt_repository.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_mistake_repository.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/mistake.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/models/streak.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/data/models/wallet_offers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/data/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);
final _now = DateTime(2026, 11, 24, 12);
const _quizId = 'intro-computing';

/// Records what the attempt fake books.
class _WalletDouble implements WalletRepository {
  Wallet wallet = const Wallet();
  int earnCalls = 0;

  @override
  Future<Wallet> earn({
    int talons = 0,
    int studyPoints = 0,
    int xp = 0,
    String? reason,
  }) async {
    earnCalls++;
    return wallet = wallet.copyWith(
      talons: wallet.talons + talons,
      studyPoints: wallet.studyPoints + studyPoints,
      xp: wallet.xp + xp,
    );
  }

  @override
  Future<Wallet> fetchWallet() async => wallet;

  @override
  Future<Streak> fetchStreak() => throw UnimplementedError();

  @override
  Future<Wallet> spendTalons(int amount, {required String reason}) =>
      throw UnimplementedError();

  @override
  Future<List<TalonEntry>> fetchTalonHistory() => throw UnimplementedError();

  @override
  Future<WalletOffers> fetchWalletOffers() => throw UnimplementedError();
}

void main() {
  late FakeQuizRepository quizzes;
  late FakeMistakeRepository mistakes;
  late _WalletDouble wallet;
  late FakeAttemptRepository repo;

  FakeAttemptRepository build(FakeConfig config) => FakeAttemptRepository(
    config,
    quizzes: quizzes,
    mistakes: mistakes,
    wallet: wallet,
    clock: () => _now,
  );

  setUp(() {
    quizzes = FakeQuizRepository(FakeConfig.instant);
    mistakes = FakeMistakeRepository(FakeConfig.instant);
    wallet = _WalletDouble();
    repo = build(FakeConfig.instant);
  });

  Future<Attempt> start() => repo.startAttempt(
    quizId: _quizId,
    mode: GameMode.standard,
    settings: const GameSettings(),
  );

  test('seeded attempts match 132', () async {
    final a0 = await repo.fetchAttempt('attempt-0');
    expect((a0.correctCount, a0.total, a0.percent), (12, 20, 60));
    final a1 = await repo.fetchAttempt('attempt-1');
    expect((a1.correctCount, a1.total, a1.percent), (16, 20, 80));
    expect((a1.studyPointsEarned, a1.xpEarned), (8, 40));
    expect(a1.quizId, _quizId);
    expect(a1.finishedAt, isNotNull);
    expect((await repo.fetchPreviousAttempt('attempt-1'))?.id, 'attempt-0');
    expect(await repo.fetchPreviousAttempt('attempt-0'), isNull);
  });

  test('a Standard game in one question type keeps its type and count '
      '(D-37)', () async {
    final a = await repo.startAttempt(
      quizId: _quizId,
      mode: GameMode.standard,
      settings: const GameSettings(),
      format: QuizFormat.multipleChoice,
      total: 15,
    );
    expect(a.format, QuizFormat.multipleChoice);
    expect(a.total, 15);
    final saved = await repo.fetchAttempt(a.id);
    expect((saved.format, saved.total), (QuizFormat.multipleChoice, 15));
    expect((await start()).format, isNull);
  });

  test(
    'startAttempt creates attempt-2 with 5 hearts and 20 questions',
    () async {
      final a = await start();
      expect(a.id, 'attempt-2');
      expect(a.total, 20);
      expect(a.heartsLeft, 5);
      expect(a.startedAt, _now);
      expect(a.finishedAt, isNull);
      expect((await start()).id, 'attempt-3');
      expect((await repo.fetchPreviousAttempt('attempt-2'))?.id, 'attempt-1');
    },
  );

  test(
    'full flow: wrong, correct answers, finish books points and XP',
    () async {
      final a = await start();
      final qs = await quizzes.fetchQuestions(_quizId);

      // Question 3 wrong: a heart is lost and the miss is recorded.
      var r = await repo.recordAnswer(
        a.id,
        AnswerRecord(questionId: qs[2].id, chosenIndex: 1, isCorrect: false),
      );
      expect(r.heartsLeft, 4);
      var ram = (await mistakes.fetchMistakes()).firstWhere(
        (e) => e.questionId == qs[2].id,
      );
      expect(ram.missCount, 4);

      // Retry correctly: the record is replaced, no refund, no second miss.
      r = await repo.recordAnswer(
        a.id,
        AnswerRecord(
          questionId: qs[2].id,
          chosenIndex: qs[2].correctIndex,
          isCorrect: true,
          tries: 2,
        ),
      );
      expect(r.answers, hasLength(1));
      expect(r.answers.single.isCorrect, isTrue);
      expect(r.heartsLeft, 4);
      ram = (await mistakes.fetchMistakes()).firstWhere(
        (e) => e.questionId == qs[2].id,
      );
      expect(ram.missCount, 4);

      // Questions 1-2 and 4-16 correct, 17-19 wrong: 16 correct in all.
      for (var i = 0; i < 19; i++) {
        if (i == 2) continue;
        r = await repo.recordAnswer(
          a.id,
          AnswerRecord(
            questionId: qs[i].id,
            chosenIndex: qs[i].correctIndex,
            isCorrect: i < 16,
          ),
        );
      }
      final done = await repo.finishAttempt(a.id);
      expect(done.finishedAt, _now);
      expect(done.correctCount, 16);
      expect(done.percent, 80);
      expect((done.studyPointsEarned, done.xpEarned), (8, 40));
      expect((wallet.wallet.studyPoints, wallet.wallet.xp), (8, 40));

      // Finishing again changes nothing.
      await repo.finishAttempt(a.id);
      expect(wallet.earnCalls, 1);
      expect((await repo.fetchAttempt(a.id)).correctCount, 16);
    },
  );

  test('a reveal after a wrong answer keeps one miss and one heart', () async {
    final a = await start();
    final q = (await quizzes.fetchQuestions(_quizId)).first;
    await repo.recordAnswer(
      a.id,
      AnswerRecord(questionId: q.id, chosenIndex: 0, isCorrect: false),
    );
    final r = await repo.recordAnswer(
      a.id,
      AnswerRecord(
        questionId: q.id,
        chosenIndex: 0,
        isCorrect: false,
        tries: 2,
        wasRevealed: true,
      ),
    );
    expect(r.heartsLeft, 4);
    final added = (await mistakes.fetchMistakes()).firstWhere(
      (e) => e.questionId == q.id,
    );
    expect(
      (added.missCount, added.prompt, added.classCode),
      (1, q.prompt, 'ITE13'),
    );
  });

  test('a run without hearts keeps them on a wrong answer', () async {
    for (final kind in [AttemptKind.generated, AttemptKind.mistakePractice]) {
      final a = await repo.startAttempt(
        quizId: _quizId,
        mode: GameMode.standard,
        settings: const GameSettings(),
        kind: kind,
      );
      expect(a.kind, kind);
      expect((await repo.fetchAttempt(a.id)).kind, kind);
      final q = (await quizzes.fetchQuestions(_quizId)).first;
      final r = await repo.recordAnswer(
        a.id,
        AnswerRecord(questionId: q.id, chosenIndex: 0, isCorrect: false),
      );
      expect(r.heartsLeft, 5, reason: kind.name);
    }
    expect((await start()).kind, AttemptKind.game);
  });

  test('a correct answer costs nothing and records no miss', () async {
    final a = await start();
    final q = (await quizzes.fetchQuestions(_quizId)).first;
    final r = await repo.recordAnswer(
      a.id,
      AnswerRecord(questionId: q.id, chosenIndex: 1, isCorrect: true),
    );
    expect(r.heartsLeft, 5);
    expect(
      (await mistakes.fetchMistakes()).where((e) => e.questionId == q.id),
      isEmpty,
    );
  });

  test('a perfect run earns +10 study points and +50 XP', () async {
    final a = await start();
    final qs = await quizzes.fetchQuestions(_quizId);
    for (final q in qs) {
      await repo.recordAnswer(
        a.id,
        AnswerRecord(
          questionId: q.id,
          chosenIndex: q.correctIndex,
          isCorrect: true,
        ),
      );
    }
    final done = await repo.finishAttempt(a.id);
    expect((done.studyPointsEarned, done.xpEarned), (10, 50));
  });

  test('a practice run is scored but earns nothing', () async {
    for (final kind in [AttemptKind.generated, AttemptKind.mistakePractice]) {
      final a = await repo.startAttempt(
        quizId: 'number-systems',
        mode: GameMode.standard,
        settings: const GameSettings(),
        kind: kind,
      );
      expect(a.total, 10);
      for (final q in await quizzes.fetchQuestions('number-systems')) {
        await repo.recordAnswer(
          a.id,
          AnswerRecord(
            questionId: q.id,
            chosenIndex: q.correctIndex,
            isCorrect: true,
          ),
        );
      }
      final done = await repo.finishAttempt(a.id);
      expect(done.finishedAt, _now, reason: kind.name);
      expect(done.correctCount, 10, reason: kind.name);
      expect((done.studyPointsEarned, done.xpEarned), (0, 0));
    }
    expect(wallet.earnCalls, 0);
    expect(AttemptKind.game.awardsPoints, isTrue);
  });

  group('mistake practice (QS4)', () {
    const ram = '$_quizId-q3';

    MistakeEntry entry(List<MistakeEntry> all, String id) =>
        all.firstWhere((e) => e.questionId == id);

    test('practises the due questions that have answers: QS4 RAM', () async {
      final a = await repo.startMistakePractice();
      expect(a, isNotNull);
      expect(a!.kind, AttemptKind.mistakePractice);
      expect(a.total, 1, reason: 'only the RAM sample has answers');
      expect((await repo.fetchAttempt(a.id)).quizId, a.quizId);

      final quiz = await quizzes.fetchQuiz(a.quizId);
      expect(
        (quiz.title, quiz.classCode, quiz.questionCount),
        ('Mistake practice', 'ITE13', 1),
      );
      final q = (await quizzes.fetchQuestions(a.quizId)).single;
      expect(q.id, ram);
      expect(q.prompt, 'What does RAM stand for?');
      expect(q.options, [
        'Read Access Memory',
        'Rapid Application Module',
        'Random Access Memory',
        'Read-Only Application Memory',
      ]);
      expect(q.options[q.correctIndex], 'Random Access Memory');
      expect(q.category, 'ITE13 · Missed 3 times');
      expect(q.sourceLabel, 'ITE13 · Computer Basics');
      expect(q.explanation, startsWith('RAM holds the data'));
      // The practice set is not one of the user's quizzes.
      expect(
        (await quizzes.fetchQuizzes()).map((q) => q.id),
        isNot(contains(a.quizId)),
      );
    });

    test('follows the class, and is null with nothing to practise', () async {
      expect(await repo.startMistakePractice(classCode: 'ITE13'), isNotNull);
      expect(await repo.startMistakePractice(classCode: 'CSC126'), isNull);
      expect(await repo.startMistakePractice(classCode: 'IS109'), isNull);
    });

    test('a right answer counts towards mastery, once per question', () async {
      final a = (await repo.startMistakePractice())!;
      final q = (await quizzes.fetchQuestions(a.quizId)).single;
      final right = AnswerRecord(
        questionId: q.id,
        chosenIndex: q.correctIndex,
        isCorrect: true,
      );
      final after = await repo.recordAnswer(a.id, right);
      expect(after.heartsLeft, Attempt.maxHearts);
      var ramEntry = entry(await mistakes.fetchMistakes(), ram);
      expect((ramEntry.missCount, ramEntry.correctStreak), (3, 1));
      // The same question recorded again changes nothing.
      await repo.recordAnswer(a.id, right);
      ramEntry = entry(await mistakes.fetchMistakes(), ram);
      expect(ramEntry.correctStreak, 1);

      final done = await repo.finishAttempt(a.id);
      expect(done.correctCount, 1);
      expect((done.studyPointsEarned, done.xpEarned), (0, 0));
      expect(wallet.earnCalls, 0);

      // A second right practice masters it: nothing is left to practise.
      final b = (await repo.startMistakePractice())!;
      expect(b.quizId, isNot(a.quizId));
      await repo.recordAnswer(b.id, right);
      expect(entry(await mistakes.fetchMistakes(), ram).isMastered, isTrue);
      expect(await repo.startMistakePractice(), isNull);
    });

    test('a wrong answer is another miss and restarts the streak', () async {
      final a = (await repo.startMistakePractice())!;
      final q = (await quizzes.fetchQuestions(a.quizId)).single;
      await repo.recordAnswer(
        a.id,
        AnswerRecord(questionId: q.id, chosenIndex: 0, isCorrect: false),
      );
      final ramEntry = entry(await mistakes.fetchMistakes(), ram);
      expect((ramEntry.missCount, ramEntry.correctStreak), (4, 0));
      final total = (await mistakes.fetchSummary()).total;
      expect(total, 38, reason: 'no new entry');
    });

    test('a question missed in a game can be practised next', () async {
      final game = await start();
      final q1 = (await quizzes.fetchQuestions(_quizId)).first;
      await repo.recordAnswer(
        game.id,
        AnswerRecord(questionId: q1.id, chosenIndex: 0, isCorrect: false),
      );
      final a = (await repo.startMistakePractice())!;
      final qs = await quizzes.fetchQuestions(a.quizId);
      expect(qs.map((q) => q.id), [ram, q1.id]);
      expect(qs.last.options, q1.options);
      expect(qs.last.category, 'ITE13 · Missed 1 time');
      expect(qs.last.sourceLabel, q1.sourceLabel);
    });

    test('the empty scenario has nothing to practise', () async {
      expect(await build(_empty).startMistakePractice(), isNull);
    });

    test('the error scenario throws', () async {
      await expectLater(
        build(_error).startMistakePractice(),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  group('reader quiz (RQ1)', () {
    const sentence = 'For example, typing on a keyboard provides input.';

    Future<Attempt?> quizMe(String materialId, {FakeAttemptRepository? on}) =>
        (on ?? repo).startReaderQuiz(materialId: materialId, text: sentence);

    test('asks week 1 the keyboard question, as quick practice', () async {
      final a = await quizMe('week-1');
      expect(a, isNotNull);
      expect(a!.kind, AttemptKind.readerQuiz);
      expect((a.total, a.heartsLeft), (1, Attempt.maxHearts));

      final quiz = await quizzes.fetchQuiz(a.quizId);
      expect(
        (quiz.title, quiz.classCode, quiz.questionCount),
        ('Quick practice', 'ITE13', 1),
      );
      final q = (await quizzes.fetchQuestions(a.quizId)).single;
      expect(q.prompt, 'Which device is used to enter text into a computer?');
      expect(q.options, ['Monitor', 'Printer', 'Keyboard', 'Speaker']);
      expect(q.options[q.correctIndex], 'Keyboard');
      expect(q.category, 'Week 1 · Computer Basics');
      expect(q.sourceLabel, 'Week 1 · Computer Basics');
      expect(
        (await quizzes.fetchQuizzes()).map((q) => q.id),
        isNot(contains(a.quizId)),
        reason: "not one of the user's quizzes",
      );
      // Each start is a quiz of its own.
      expect((await quizMe('week-1'))!.quizId, isNot(a.quizId));
    });

    test('asks week 2 a Number Systems question', () async {
      final a = (await quizMe('week-2'))!;
      final q = (await quizzes.fetchQuestions(a.quizId)).single;
      expect(q.category, 'Week 2 · Number Systems');
    });

    test('is null for a reviewer with no question yet', () async {
      expect(await quizMe('week-3'), isNull);
      expect(await quizMe('data-structures-reviewer'), isNull);
    });

    test('a wrong answer files a miss; finishing earns nothing', () async {
      final a = (await quizMe('week-1'))!;
      final q = (await quizzes.fetchQuestions(a.quizId)).single;
      final before = (await mistakes.fetchSummary()).total;
      final after = await repo.recordAnswer(
        a.id,
        AnswerRecord(
          questionId: q.id,
          chosenIndex: 0,
          isCorrect: false,
          wasRevealed: true,
        ),
      );
      expect(after.heartsLeft, Attempt.maxHearts, reason: 'no hearts');
      expect((await mistakes.fetchSummary()).total, before + 1);

      final done = await repo.finishAttempt(a.id);
      expect(done.finishedAt, isNotNull);
      expect((done.studyPointsEarned, done.xpEarned), (0, 0));
      expect(wallet.earnCalls, 0);
    });

    test('an unknown material throws', () async {
      await expectLater(quizMe('nope'), throwsA(isA<RepositoryException>()));
    });

    test('the empty scenario has no question; the error one throws', () async {
      expect(await quizMe('week-1', on: build(_empty)), isNull);
      await expectLater(
        quizMe('week-1', on: build(_error)),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  group('assigned quiz (AQ1)', () {
    const quizId = 'ite13-quiz-4';

    test("serves Quiz 4: Normalization, not listed as the user's", () async {
      final quiz = await quizzes.fetchQuiz(quizId);
      expect(
        (quiz.title, quiz.classCode, quiz.questionCount),
        ('Quiz 4: Normalization', 'ITE13', 2),
      );
      final qs = await quizzes.fetchQuestions(quizId);
      expect(qs.map((q) => q.prompt), [
        'What is the main purpose of database normalization?',
        'Which change helps a table meet first normal form (1NF)?',
      ]);
      expect(qs.first.category, 'ITE13 · Normalization · Demo only');
      expect(
        (await quizzes.fetchQuizzes()).map((q) => q.id),
        isNot(contains(quizId)),
      );
    });

    test('a wrong answer files nothing; submitting earns nothing', () async {
      final a = await repo.startAttempt(
        quizId: quizId,
        mode: GameMode.standard,
        settings: const GameSettings(),
        kind: AttemptKind.assigned,
      );
      final q = (await quizzes.fetchQuestions(quizId)).first;
      final before = (await mistakes.fetchSummary()).total;
      final after = await repo.recordAnswer(
        a.id,
        AnswerRecord(questionId: q.id, chosenIndex: 3, isCorrect: false),
      );
      expect(after.heartsLeft, Attempt.maxHearts);
      expect((await mistakes.fetchSummary()).total, before);

      final done = await repo.finishAttempt(a.id);
      expect(done.finishedAt, isNotNull);
      expect((done.studyPointsEarned, done.xpEarned), (0, 0));
      expect(wallet.earnCalls, 0);
    });
  });

  test('unknown ids throw', () async {
    await expectLater(
      repo.fetchAttempt('nope'),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      repo.startAttempt(
        quizId: 'nope',
        mode: GameMode.standard,
        settings: const GameSettings(),
      ),
      throwsA(isA<RepositoryException>()),
    );
    final a = await start();
    await expectLater(
      repo.recordAnswer(
        a.id,
        const AnswerRecord(questionId: 'nope', chosenIndex: 0, isCorrect: true),
      ),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('empty scenario still plays (attempts are not a list)', () async {
    final r = build(_empty);
    expect((await r.fetchAttempt('attempt-1')).percent, 80);
    expect(await r.fetchPreviousAttempt('attempt-1'), isNull);
  });

  test('error scenario throws RepositoryException', () async {
    final r = build(_error);
    await expectLater(
      r.fetchAttempt('attempt-1'),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      r.finishAttempt('attempt-1'),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      r.fetchPreviousAttempt('attempt-1'),
      throwsA(isA<RepositoryException>()),
    );
    final failing = FakeAttemptRepository(
      _error,
      quizzes: FakeQuizRepository(_error),
      mistakes: mistakes,
      wallet: wallet,
    );
    await expectLater(
      failing.startAttempt(
        quizId: _quizId,
        mode: GameMode.standard,
        settings: const GameSettings(),
      ),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      failing.recordAnswer(
        'attempt-1',
        const AnswerRecord(questionId: 'x', chosenIndex: 0, isCorrect: true),
      ),
      throwsA(isA<RepositoryException>()),
    );
    expect(wallet.earnCalls, 0);
  });
}
