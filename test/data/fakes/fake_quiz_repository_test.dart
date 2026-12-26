import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_quiz_repository.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  late FakeQuizRepository repo;
  setUp(() => repo = FakeQuizRepository(FakeConfig.instant));

  test('sample quiz matches 122 and 123', () async {
    final quizzes = await repo.fetchQuizzes();
    expect(quizzes.map((q) => q.id), [
      'intro-computing',
      'number-systems',
      'programming-basics',
    ]);
    final q = quizzes.first;
    expect(q.id, 'intro-computing');
    expect(q.title, 'Intro to Computing Quiz');
    expect(q.classCode, 'ITE13');
    expect(q.questionCount, 20);
    expect(q.difficulty, Difficulty.mixed);
    expect(q.types, {QuestionType.multipleChoice, QuestionType.identification});
    expect(q.bestPercent, 85);
    expect((await repo.fetchQuiz('intro-computing')).title, q.title);
    expect((await repo.fetchContinueQuiz())?.id, 'intro-computing');
  });

  test('the code quiz serves its 8 questions, each with code (D-50)', () async {
    final questions = await repo.fetchQuestions('programming-basics');
    expect(questions, hasLength(8));
    expect(questions.every((q) => q.code != null), isTrue);
  });

  test(
    'the 20 questions are well formed and the first is the design one',
    () async {
      final qs = await repo.fetchQuestions('intro-computing');
      expect(qs, hasLength(20));
      expect(qs.map((q) => q.id).toSet(), hasLength(20));
      final first = qs.first;
      expect(
        first.prompt,
        'Which part of the computer carries out instructions from programs?',
      );
      expect(first.options, [
        'Monitor',
        'Central Processing Unit',
        'Hard drive',
        'Keyboard',
      ]);
      expect(first.options[first.correctIndex], 'Central Processing Unit');
      expect(
        qs[1].prompt,
        'Which device is used to enter text into a computer?',
      );
      for (final q in qs) {
        expect(q.sourceLabel, 'Week 1 · Computer Basics');
        expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
        expect(
          q.type,
          anyOf(QuestionType.multipleChoice, QuestionType.trueOrFalse),
        );
      }
    },
  );

  test('the Number Systems quiz matches CS5', () async {
    final q = await repo.fetchQuiz('number-systems');
    expect(q.title, 'Week 2: Number Systems Quiz');
    expect(q.classCode, 'ITE13');
    expect(q.questionCount, 10);
    expect(q.isAiGenerated, isTrue);
    expect(q.bestPercent, isNull);
  });

  test('the 10 Number Systems questions are QS1 and GQ1–GQ27', () async {
    final qs = await repo.fetchQuestions('number-systems');
    expect(qs, hasLength(10));
    expect(qs.map((q) => q.id).toSet(), hasLength(10));
    String answer(Question q) => q.options[q.correctIndex];
    expect(
      qs.first.prompt,
      'What is the decimal value of the binary number 1010?',
    );
    expect(qs.first.options, ['8', '10', '12', '16']);
    expect(qs.map(answer), [
      '10',
      '110',
      '10',
      '1',
      '8',
      '16',
      '10',
      '11',
      'Octal',
      '15',
    ]);
    expect(
      qs.first.explanation,
      'From left to right, the digits in 1010 have place values of 8, 4, 2, '
      'and 1. The 1s are in the 8 and 2 places, so 8 + 2 = 10.',
    );
    for (final q in qs) {
      expect(q.type, QuestionType.multipleChoice);
      expect(q.options, hasLength(4));
      expect(q.category, 'Week 2 · Number Systems');
      expect(q.sourceLabel, 'Week 2 · Number Systems');
      expect(q.explanation, isNot(startsWith('Correct answer')));
    }
  });

  test('addQuiz puts the quiz first and serves its questions', () async {
    const quiz = Quiz(
      id: 'new',
      title: 'New',
      classCode: 'ITE13',
      questionCount: 1,
      difficulty: Difficulty.easy,
    );
    const question = Question(id: 'new-q1', prompt: 'P', correctIndex: 0);
    repo.addQuiz(quiz, const [question]);
    expect((await repo.fetchQuizzes()).first.id, 'new');
    expect((await repo.fetchQuestions('new')).single.id, 'new-q1');
    expect((await repo.fetchContinueQuiz())?.id, 'intro-computing');
  });

  test("a friend's shared quiz is served but not listed (D-43)", () async {
    final quiz = await repo.fetchQuiz(networkingBasicsQuizId);
    expect(quiz.title, 'Networking Basics Quiz');
    final questions = await repo.fetchQuestions(networkingBasicsQuizId);
    expect(questions, hasLength(quiz.questionCount));
    for (final q in questions) {
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
    }
    expect(
      (await repo.fetchQuizzes()).map((q) => q.id),
      isNot(contains(networkingBasicsQuizId)),
    );
  });

  test('a practice set is served but not listed', () async {
    const set = Quiz(
      id: 'practice-1',
      title: 'Mistake practice',
      classCode: 'ITE13',
      questionCount: 1,
      difficulty: Difficulty.mixed,
    );
    const question = Question(id: 'p-q1', prompt: 'P', correctIndex: 0);
    repo.addPracticeSet(set, const [question]);
    expect((await repo.fetchQuiz('practice-1')).title, 'Mistake practice');
    expect((await repo.fetchQuestions('practice-1')).single.id, 'p-q1');
    expect(
      (await repo.fetchQuizzes()).map((q) => q.id),
      isNot(contains('practice-1')),
    );
  });

  test('unknown quiz id throws', () async {
    await expectLater(
      repo.fetchQuiz('nope'),
      throwsA(isA<RepositoryException>()),
    );
    await expectLater(
      repo.fetchQuestions('nope'),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('empty scenario returns empty lists and no continue quiz', () async {
    final r = FakeQuizRepository(_empty);
    expect(await r.fetchQuizzes(), isEmpty);
    expect(await r.fetchQuestions('intro-computing'), isEmpty);
    expect(await r.fetchContinueQuiz(), isNull);
  });

  test('error scenario throws RepositoryException', () async {
    final r = FakeQuizRepository(_error);
    for (final call in <Future<Object?> Function()>[
      r.fetchQuizzes,
      () => r.fetchQuiz('intro-computing'),
      () => r.fetchQuestions('intro-computing'),
      r.fetchContinueQuiz,
    ]) {
      await expectLater(call(), throwsA(isA<RepositoryException>()));
    }
  });
}
