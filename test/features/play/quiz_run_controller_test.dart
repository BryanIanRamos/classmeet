import 'dart:async';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/quiz_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/mistake_bank_controller.dart';
import 'package:classmeet/features/play/application/quiz_formats.dart';
import 'package:classmeet/features/play/application/quiz_run_controller.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Question _q(int n, {QuestionType type = QuestionType.multipleChoice}) =>
    Question(
      id: 'q$n',
      prompt: 'Question $n',
      type: type,
      options: type == QuestionType.identification
          ? const ['Central Processing Unit']
          : const ['A', 'B', 'C', 'D'],
      correctIndex: type == QuestionType.identification ? 0 : 1,
    );

class _Quizzes implements QuizRepository {
  _Quizzes(this.questions);

  final List<Question> questions;

  @override
  Future<Quiz> fetchQuiz(String quizId) async => Quiz(
    id: quizId,
    title: 'Quiz',
    classCode: 'ITE13',
    questionCount: questions.length,
    difficulty: Difficulty.mixed,
  );

  @override
  Future<List<Question>> fetchQuestions(String quizId) async => questions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records answers like the fake, holding or failing them on request.
class _Attempts implements AttemptRepository {
  _Attempts(this.attempt);

  Attempt attempt;
  final recorded = <AnswerRecord>[];
  int finishes = 0;
  bool fail = false;
  Completer<void>? gate;

  Future<void> _wait() async {
    await gate?.future;
    if (fail) throw const RepositoryException('attempts');
  }

  @override
  Future<Attempt> fetchAttempt(String attemptId) async => attempt;

  @override
  Future<Attempt> recordAnswer(String attemptId, AnswerRecord answer) async {
    await _wait();
    recorded.add(answer);
    return attempt = attempt.copyWith(
      answers: [
        for (final a in attempt.answers)
          if (a.questionId != answer.questionId) a,
        answer,
      ],
      heartsLeft:
          attempt.kind.hasHearts && !answer.isCorrect && !answer.wasRevealed
          ? attempt.heartsLeft - 1
          : attempt.heartsLeft,
    );
  }

  @override
  Future<Attempt> finishAttempt(String attemptId) async {
    await _wait();
    finishes++;
    return attempt = attempt.copyWith(
      finishedAt: DateTime(2026),
      correctCount: attempt.answers.where((a) => a.isCorrect).length,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Attempts attempts;
  late ProviderContainer c;
  late ProviderSubscription<AsyncValue<QuizRun>> sub;

  Future<void> open({
    List<Question>? questions,
    Attempt? attempt,
    bool ask = true,
    int hearts = Attempt.maxHearts,
  }) async {
    final list = questions ?? [_q(1), _q(2), _q(3)];
    attempts = _Attempts(
      attempt ??
          Attempt(
            id: 'run',
            quizId: 'quiz',
            settings: GameSettings(askBeforeReveal: ask),
            heartsLeft: hearts,
            startedAt: DateTime(2026),
            total: list.length,
          ),
    );
    c = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        attemptRepositoryProvider.overrideWithValue(attempts),
        quizRepositoryProvider.overrideWithValue(_Quizzes(list)),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    sub = c.listen(quizRunControllerProvider('run'), (_, _) {});
    await c.read(quizRunControllerProvider('run').future);
  }

  QuizRun run() => c.read(quizRunControllerProvider('run')).requireValue;
  QuizRunController controller() =>
      c.read(quizRunControllerProvider('run').notifier);

  Future<void> answer(int index) async {
    controller().select(index);
    await controller().check();
  }

  test('starts at the first question with nothing picked', () async {
    await open();
    expect(run().number, 1);
    expect(run().total, 3);
    expect(run().phase, QuizRunPhase.answering);
    expect(run().canAnswer, isTrue);
    expect(run().canCheck, isFalse);
    expect(run().heartsLeft, 5);
    await controller().check();
    expect(attempts.recorded, isEmpty, reason: 'nothing to check');
  });

  test('a right first answer: 10 points, then the next question', () async {
    await open();
    await answer(1);
    expect(run().phase, QuizRunPhase.correct);
    expect(run().pointsEarned, 10);
    expect(run().heartsLeft, 5);
    expect(attempts.recorded.single.isCorrect, isTrue);
    expect(attempts.recorded.single.tries, 1);
    controller().select(0);
    expect(run().selected, 1, reason: 'locked');
    await controller().next();
    expect(run().number, 2);
    expect(run().selected, isNull);
    expect(run().tries, 0);
    expect(run().phase, QuizRunPhase.answering);
  });

  test('a wrong answer costs a heart and asks', () async {
    await open();
    await answer(0);
    expect(run().phase, QuizRunPhase.wrong);
    expect(run().heartsLeft, 4);
    expect(run().answerText, 'A');
    expect(run().correctText, 'B');
    await controller().next();
    expect(run().number, 1, reason: 'the question is not over');
  });

  test('Try again: the same question; right now earns no points', () async {
    await open();
    await answer(0);
    controller().tryAgain();
    expect(run().phase, QuizRunPhase.answering);
    expect(run().selected, isNull);
    await answer(1);
    expect(run().phase, QuizRunPhase.correct);
    expect(run().tries, 2);
    expect(run().pointsEarned, 0);
    expect(attempts.recorded.last.tries, 2);
  });

  test('Reveal keeps the hearts and files the answer as revealed', () async {
    await open();
    await answer(0);
    await controller().reveal();
    expect(run().phase, QuizRunPhase.revealed);
    expect(run().heartsLeft, 4);
    expect(attempts.recorded.last.wasRevealed, isTrue);
    expect(run().askBeforeReveal, isTrue);
    await controller().next();
    expect(run().number, 2);
  });

  test("Don't ask again reveals the next wrong answer at once", () async {
    await open();
    await answer(0);
    await controller().reveal(dontAskAgain: true);
    await controller().next();
    expect(run().askBeforeReveal, isFalse);
    await answer(0);
    expect(run().phase, QuizRunPhase.revealed);
    expect(run().heartsLeft, 3);
    expect(attempts.recorded.last.wasRevealed, isTrue);
  });

  test('the game settings can turn the question off', () async {
    await open(ask: false);
    await answer(2);
    expect(run().phase, QuizRunPhase.revealed);
    expect(attempts.recorded, hasLength(2));
  });

  test('the last heart ends the run', () async {
    await open(hearts: 1);
    await answer(0);
    expect(run().phase, QuizRunPhase.outOfHearts);
    expect(run().canContinue, isFalse);
    controller().tryAgain();
    await controller().reveal();
    expect(run().phase, QuizRunPhase.outOfHearts);
    await controller().finish();
    expect(run().finished, isNotNull);
    expect(attempts.finishes, 1);
  });

  test('the last heart is not followed by a reveal', () async {
    await open(hearts: 1, ask: false);
    await answer(0);
    expect(run().phase, QuizRunPhase.outOfHearts);
    expect(attempts.recorded, hasLength(1));
  });

  test('after the last question the run is scored, once', () async {
    await open(questions: [_q(1)]);
    final wallet = c.listen(walletProvider, (_, _) {});
    await c.read(walletProvider.future);
    var reads = 0;
    c.listen(walletProvider, (_, _) => reads++);
    await answer(1);
    attempts.gate = Completer<void>();
    unawaited(controller().next());
    unawaited(controller().next());
    expect(run().saving, isTrue);
    attempts.gate!.complete();
    await pumpEventQueue();
    expect(attempts.finishes, 1);
    expect(run().finished!.correctCount, 1);
    expect(run().canContinue, isFalse);
    expect(reads, greaterThan(0));
    wallet.close();
  });

  test('the end also reloads a Mistake Bank under the run', () async {
    await open(questions: [_q(1)]);
    final bank = c.listen(mistakeBankControllerProvider, (_, _) {});
    await c.read(mistakeBankControllerProvider.future);
    var changes = 0;
    c.listen(mistakeBankControllerProvider, (_, _) => changes++);
    await answer(1);
    expect(changes, 0, reason: 'an answer alone leaves the bank');
    await controller().next();
    expect(run().finished, isNotNull);
    await pumpEventQueue();
    expect(changes, greaterThan(0));
    expect(c.read(mistakeBankControllerProvider).hasValue, isTrue);
    bank.close();
  });

  test('a double tap on Check records once', () async {
    await open();
    controller().select(1);
    attempts.gate = Completer<void>();
    unawaited(controller().check());
    unawaited(controller().check());
    controller().select(0);
    attempts.gate!.complete();
    await pumpEventQueue();
    expect(attempts.recorded, hasLength(1));
    expect(run().selected, 1);
  });

  test('a failed save changes nothing and can be tried again', () async {
    await open();
    attempts.fail = true;
    await answer(1);
    expect(run().saveFailed, isTrue);
    expect(run().phase, QuizRunPhase.answering);
    expect(run().selected, 1);
    attempts.fail = false;
    await controller().check();
    expect(run().saveFailed, isFalse);
    expect(run().phase, QuizRunPhase.correct);
  });

  test('a failed end can be tried again', () async {
    await open(questions: [_q(1)]);
    await answer(1);
    attempts.fail = true;
    await controller().next();
    expect(run().saveFailed, isTrue);
    expect(run().finished, isNull);
    attempts.fail = false;
    await controller().next();
    expect(run().finished, isNotNull);
  });

  test('leaving while it saves drops the answer', () async {
    await open();
    controller().select(1);
    attempts.gate = Completer<void>();
    unawaited(controller().check());
    sub.close();
    await pumpEventQueue();
    attempts.gate!.complete();
    await pumpEventQueue();
    expect(attempts.recorded, hasLength(1), reason: 'saved all the same');
    expect(c.read(quizRunControllerProvider('run').exists), isFalse);
  });

  test('leaving while the end saves still refreshes the wallet', () async {
    await open(questions: [_q(1)]);
    final wallet = c.listen(walletProvider, (_, _) {});
    await c.read(walletProvider.future);
    var reads = 0;
    c.listen(walletProvider, (_, _) => reads++);
    await answer(1);
    attempts.gate = Completer<void>();
    unawaited(controller().next());
    sub.close();
    await pumpEventQueue();
    attempts.gate!.complete();
    await pumpEventQueue();
    expect(attempts.finishes, 1);
    expect(reads, greaterThan(0));
    wallet.close();
  });

  group('opening a run again', () {
    Attempt resumed({
      List<AnswerRecord> answers = const [],
      int hearts = 4,
      DateTime? finishedAt,
    }) => Attempt(
      id: 'run',
      quizId: 'quiz',
      answers: answers,
      heartsLeft: hearts,
      startedAt: DateTime(2026),
      finishedAt: finishedAt,
      total: 3,
    );
    const right = AnswerRecord(
      questionId: 'q1',
      chosenIndex: 1,
      isCorrect: true,
    );

    test('goes on with the first open question', () async {
      await open(attempt: resumed(answers: const [right]));
      expect(run().number, 2);
      expect(run().heartsLeft, 4);
    });

    test('a wrong answer left open counts its tries', () async {
      await open(
        attempt: resumed(
          answers: const [
            right,
            AnswerRecord(
              questionId: 'q2',
              chosenIndex: 0,
              isCorrect: false,
              tries: 2,
            ),
          ],
        ),
      );
      expect(run().number, 2);
      expect(run().tries, 2);
      expect(run().phase, QuizRunPhase.answering);
    });

    test('every question answered: only the end is left', () async {
      await open(
        questions: [_q(1)],
        attempt: resumed(answers: const [right]),
      );
      expect(run().canContinue, isTrue);
      await controller().next();
      expect(run().finished, isNotNull);
    });

    test('out of hearts, and finished', () async {
      await open(attempt: resumed(hearts: 0));
      expect(run().phase, QuizRunPhase.outOfHearts);

      await open(attempt: resumed(finishedAt: DateTime(2026)));
      expect(run().finished, isNotNull);
      expect(run().canAnswer, isFalse);
    });
  });

  test('a quiz without questions has nothing to answer', () async {
    await open(questions: const []);
    expect(run().hasQuestions, isFalse);
    expect(run().canAnswer, isFalse);
    await controller().next();
    expect(attempts.finishes, 0);
  });

  test('a typed answer matches whatever its case and spacing', () async {
    await open(questions: [_q(1, type: QuestionType.identification)]);
    expect(run().isTyped, isTrue);
    expect(run().canCheck, isFalse);
    controller().setTyped('   ');
    expect(run().canCheck, isFalse);
    controller().setTyped(' central  processing UNIT ');
    expect(run().canCheck, isTrue);
    await controller().check();
    expect(run().phase, QuizRunPhase.correct);
    expect(attempts.recorded.single.chosenIndex, -1);
  });

  test('a wrong typed answer', () async {
    await open(questions: [_q(1, type: QuestionType.identification)]);
    controller().setTyped('RAM');
    await controller().check();
    expect(run().phase, QuizRunPhase.wrong);
    expect(run().answerText, 'RAM');
    expect(run().correctText, 'Central Processing Unit');
    controller().tryAgain();
    expect(run().typed, '');
  });

  test('the fake run of 20 questions earns its points', () async {
    final fake = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
    );
    addTearDown(fake.dispose);
    final attempt = await fake
        .read(attemptRepositoryProvider)
        .startAttempt(
          quizId: 'intro-computing',
          mode: GameMode.reviewerQuest,
          settings: const GameSettings(askBeforeReveal: false),
        );
    expect(attempt.settings.askBeforeReveal, isFalse);
    final provider = quizRunControllerProvider(attempt.id);
    fake.listen(provider, (_, _) {});
    await fake.read(provider.future);
    final notifier = fake.read(provider.notifier);
    for (var i = 0; i < 20; i++) {
      final current = fake.read(provider).requireValue;
      expect(current.number, i + 1);
      notifier.select(current.question.correctIndex);
      await notifier.check();
      await notifier.next();
    }
    final done = fake.read(provider).requireValue.finished!;
    expect(done.percent, 100);
    expect(done.studyPointsEarned, 10);
    expect(done.xpEarned, 50);
  });

  group('a Standard game in one question type (D-37)', () {
    Future<(ProviderContainer, String)> start(QuizFormat format) async {
      final fake = ProviderContainer(
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
        retry: (_, _) => null,
      );
      addTearDown(fake.dispose);
      final questions = await fake
          .read(quizRepositoryProvider)
          .fetchQuestions('intro-computing');
      final attempt = await fake
          .read(attemptRepositoryProvider)
          .startAttempt(
            quizId: 'intro-computing',
            mode: GameMode.standard,
            settings: const GameSettings(askBeforeReveal: false),
            format: format,
            total: QuizFormats.countOf(questions, format),
          );
      fake.listen(quizRunControllerProvider(attempt.id), (_, _) {});
      await fake.read(quizRunControllerProvider(attempt.id).future);
      return (fake, attempt.id);
    }

    test('asks every question turned into the type', () async {
      final (fake, id) = await start(QuizFormat.trueOrFalse);
      final current = fake.read(quizRunControllerProvider(id)).requireValue;
      expect(current.attempt.format, QuizFormat.trueOrFalse);
      expect(current.total, 20);
      for (final q in current.questions) {
        expect(q.type, QuestionType.trueOrFalse);
        expect(q.options, hasLength(2));
      }
      // The first question was multiple choice: it asks about an answer.
      expect(current.question.claim, isNotNull);
    });

    test('identification is typed and checked against the answer', () async {
      final (fake, id) = await start(QuizFormat.identification);
      final provider = quizRunControllerProvider(id);
      final current = fake.read(provider).requireValue;
      expect(current.isTyped, isTrue);
      expect(current.total, current.questions.length);
      fake.read(provider.notifier).setTyped(current.question.options.single);
      await fake.read(provider.notifier).check();
      expect(fake.read(provider).requireValue.phase, QuizRunPhase.correct);
    });

    test('opening the attempt again asks the same run', () async {
      final (fake, id) = await start(QuizFormat.all);
      String shape(List<Question> qs) => [
        for (final q in qs) '${q.id}/${q.type.name}/${q.claim}/${q.options}',
      ].join('|');
      final first = shape(
        fake.read(quizRunControllerProvider(id)).requireValue.questions,
      );
      fake.invalidate(quizRunControllerProvider(id));
      final again = await fake.read(quizRunControllerProvider(id).future);
      expect(shape(again.questions), first);
    });
  });

  group('runs without hearts', () {
    Attempt of(AttemptKind kind) => Attempt(
      id: 'run',
      quizId: 'quiz',
      kind: kind,
      startedAt: DateTime(2026),
      total: 3,
    );

    test('a generated quiz checks a tap at once', () async {
      await open(attempt: of(AttemptKind.generated));
      expect(run().kind, AttemptKind.generated);
      expect(run().checksOnTap, isTrue);
      controller().select(1);
      await pumpEventQueue();
      expect(run().phase, QuizRunPhase.correct);
      expect(attempts.recorded.single.isCorrect, isTrue);
      // Locked now: another tap changes nothing.
      controller().select(0);
      await pumpEventQueue();
      expect(attempts.recorded, hasLength(1));
      expect(run().selected, 1);
    });

    test('a wrong tap shows the answer, costs no heart, never asks', () async {
      await open(attempt: of(AttemptKind.generated));
      expect(run().askBeforeReveal, isTrue, reason: 'the default settings');
      controller().select(0);
      await pumpEventQueue();
      expect(run().phase, QuizRunPhase.revealed);
      expect(run().heartsLeft, Attempt.maxHearts);
      expect(attempts.recorded.last.wasRevealed, isTrue);
    });

    test('a typed question in a generated quiz waits for Check', () async {
      await open(
        attempt: of(AttemptKind.generated),
        questions: [_q(1, type: QuestionType.identification)],
      );
      expect(run().checksOnTap, isFalse);
    });

    test('a failed tap check can be tried again with Check', () async {
      await open(attempt: of(AttemptKind.generated));
      attempts.fail = true;
      controller().select(1);
      await pumpEventQueue();
      expect(run().saveFailed, isTrue);
      expect(run().phase, QuizRunPhase.answering);
      expect(run().selected, 1);
      attempts.fail = false;
      await controller().check();
      expect(run().phase, QuizRunPhase.correct);
    });

    test('mistake practice checks with the button and reveals', () async {
      await open(attempt: of(AttemptKind.mistakePractice));
      expect(run().checksOnTap, isFalse);
      controller().select(0);
      await pumpEventQueue();
      expect(run().phase, QuizRunPhase.answering, reason: 'waits for Check');
      await controller().check();
      expect(run().phase, QuizRunPhase.revealed);
      expect(run().heartsLeft, Attempt.maxHearts);
    });

    test('a game still asks before revealing', () async {
      await open(attempt: of(AttemptKind.game));
      expect(run().checksOnTap, isFalse);
      await answer(0);
      expect(run().phase, QuizRunPhase.wrong);
      expect(run().heartsLeft, Attempt.maxHearts - 1);
    });
  });

  test('fill in the blank and identification are typed (RQ5, RQ6)', () {
    for (final type in [
      QuestionType.identification,
      QuestionType.fillInTheBlanks,
    ]) {
      expect(
        QuizRun.isTypedQuestion(
          Question(
            id: 'q',
            prompt: 'Binary uses the digits 0 and ____.',
            type: type,
            options: const ['1'],
            correctIndex: 0,
          ),
        ),
        isTrue,
        reason: type.name,
      );
    }
    expect(QuizRun.isTypedQuestion(_q(1)), isFalse);
    expect(
      QuizRun.isTypedQuestion(_q(1, type: QuestionType.trueOrFalse)),
      isFalse,
    );
  });
}
