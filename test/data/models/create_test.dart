import 'package:classmeet/data/models/create.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CreateTool copy, cost and design flag', () {
    expect(CreateTool.values.map((e) => e.label), [
      'Quizzes',
      'Flashcards',
      'Visual summaries',
      'Step-by-step explanations',
      'Reading summaries',
      'Manual quiz',
      'Manual reviewer',
    ]);
    expect(CreateTool.values.map((e) => e.caption), [
      'Test your knowledge as you go',
      'Review key terms and concepts',
      'Learn with diagrams and mind maps',
      'Break down difficult topics',
      'Review the key points quickly',
      "Create and test what you've learned",
      'Write your own notes into a reviewer',
    ]);
    expect(CreateTool.values.map((e) => e.talonCost), [
      2,
      1,
      1,
      1,
      null,
      null,
      null,
    ]);
    expect(CreateTool.values.where((e) => e.isDesigned), [CreateTool.quizzes]);
  });

  test('Difficulty and QuestionType labels', () {
    expect(Difficulty.values.map((e) => e.label), ['Easy', 'Mixed', 'Hard']);
    expect(QuestionType.values.map((e) => e.label), [
      'Multiple choice',
      'True or false',
      'Fill-in-the-Blanks',
      'Identification',
    ]);
  });

  test('Draft', () {
    final d = Draft(
      id: 'd',
      title: 'Intro',
      tool: CreateTool.manualQuiz,
      updatedAt: DateTime(2026),
    );
    final c = d.copyWith();
    expect(
      [c.id, c.title, c.tool, c.updatedAt],
      ['d', 'Intro', CreateTool.manualQuiz, DateTime(2026)],
    );
    expect(d.copyWith(title: 'X').tool, CreateTool.manualQuiz);
  });

  test('QuizSetup', () {
    const s = QuizSetup(title: 't', sourceMaterialId: 'm');
    expect(s.questionCount, 10);
    expect(s.difficulty, Difficulty.mixed);
    expect(QuizSetup.questionCountChoices, [5, 10, 15, 20]);
    final c = s.copyWith();
    expect(c.sourceMaterialId, 'm');
    expect(c.title, 't');
    expect(c.questionCount, 10);
    expect(c.difficulty, Difficulty.mixed);
    expect(c.questionTypes, s.questionTypes);
    expect(c.showExplanations, isTrue);
    expect(c.shuffle, isTrue);
    final d = s.copyWith(questionCount: 20);
    expect(d.questionCount, 20);
    expect(d.title, 't');
  });

  test('GenerationJob', () {
    const j = GenerationJob(id: 'j', done: 3, total: 10);
    expect(j.stage, GenerationStage.reading);
    expect(j.fraction, closeTo(0.3, 1e-9));
    expect(j.copyWith(total: 0).fraction, 0);
    expect(j.copyWith(done: 20).fraction, 1);
    final c = j.copyWith();
    expect([c.id, c.done, c.total, c.stage], ['j', 3, 10, j.stage]);
    expect(c.setup, isNull);
    expect(c.quizId, isNull);
    final d = j.copyWith(stage: GenerationStage.saving, quizId: 'q');
    expect(d.stage, GenerationStage.saving);
    expect(d.quizId, 'q');
    expect(d.done, 3);
  });

  test('GenerationStage copy', () {
    expect(GenerationStage.values.take(4).map((e) => e.title), [
      'Reading your material',
      'Creating questions',
      'Checking answers',
      'Saving your quiz',
    ]);
    expect(GenerationStage.values.skip(1).take(3).map((e) => e.caption), [
      'Building a balanced practice quiz',
      'Preparing answers and explanations',
      'Adding it to your study materials',
    ]);
    expect(GenerationStage.values.skip(4), [
      GenerationStage.done,
      GenerationStage.failed,
    ]);
  });

  group('ManualQuestion', () {
    const design = ManualQuestion(
      prompt: 'Which device is used to enter text?',
      answer: 'Keyboard',
      wrongChoices: ['Monitor', 'Printer', 'Speaker'],
    );

    test('multiple choice places the answer from its text (CP2, D-41)', () {
      expect(design.options, ['Monitor', 'Printer', 'Keyboard', 'Speaker']);
      expect(design.correctIndex, 2);
      // Stable, and not the same place for every question of a quiz.
      final places = {
        for (final n in [1, 2, 3, 4])
          ManualQuestion(
            prompt: 'Q$n',
            answer: 'A',
            wrongChoices: const ['B', 'C', 'D'],
          ).correctIndex,
      };
      expect(places, {0, 1, 2, 3});
      const two = ManualQuestion(
        prompt: 'Is it?',
        answer: 'Yes',
        wrongChoices: ['No'],
      );
      expect(two.options[two.correctIndex], 'Yes');
      expect(two.options, hasLength(2));
    });

    test('wrong choices drop blanks, repeats and the answer', () {
      const q = ManualQuestion(
        prompt: 'P',
        answer: ' Keyboard ',
        wrongChoices: ['', ' Mouse ', 'mouse', 'KEYBOARD', 'Pen', 'Ink', 'X'],
      );
      expect(q.filledWrongChoices, ['Mouse', 'Pen', 'Ink']);
      expect(q.options, contains('Keyboard'));
      expect(ManualQuestion.maxWrongChoices, 3);
    });

    test('true or false is a statement with True and False', () {
      const q = ManualQuestion(
        type: QuestionType.trueOrFalse,
        prompt: 'RAM keeps data when the power is off.',
        isTrue: false,
      );
      expect(q.options, ['True', 'False']);
      expect(q.correctIndex, 1);
      expect(q.copyWith(isTrue: true).correctIndex, 0);
      expect(q.isComplete, isTrue);
    });

    test('typed questions hold only their answer', () {
      const id = ManualQuestion(
        type: QuestionType.identification,
        prompt: 'The brain of the computer',
        answer: ' CPU ',
      );
      expect(id.options, ['CPU']);
      expect(id.correctIndex, 0);
      const blank = ManualQuestion(
        type: QuestionType.fillInTheBlanks,
        prompt: 'Binary uses the digits 0 and ____.',
        answer: '1',
      );
      expect(blank.options, ['1']);
      expect(blank.isComplete, isTrue);
    });

    test('issue names the first thing missing', () {
      expect(const ManualQuestion().issue, ManualQuestionIssue.noPrompt);
      expect(design.copyWith(answer: ' ').issue, ManualQuestionIssue.noAnswer);
      expect(
        design.copyWith(wrongChoices: ['', 'keyboard']).issue,
        ManualQuestionIssue.noWrongChoice,
      );
      const blank = ManualQuestion(
        type: QuestionType.fillInTheBlanks,
        prompt: 'Binary uses 0 and 1.',
        answer: '1',
      );
      expect(blank.issue, ManualQuestionIssue.noBlank);
      expect(blank.copyWith(prompt: 'Binary uses 0 and __.').issue, isNull);
      const typed = ManualQuestion(
        type: QuestionType.identification,
        prompt: 'P',
      );
      expect(typed.issue, ManualQuestionIssue.noAnswer);
      expect(typed.copyWith(answer: 'a' * 40).issue, isNull);
      expect(
        typed.copyWith(answer: 'a' * 41).issue,
        ManualQuestionIssue.answerTooLong,
      );
      // A multiple-choice answer may be long.
      expect(design.copyWith(answer: 'a' * 60).issue, isNull);
      expect(ManualQuestionIssue.noBlank.message, 'Mark the blank with ____');
    });

    test('isBlank until something is written', () {
      expect(const ManualQuestion().isBlank, isTrue);
      expect(const ManualQuestion(wrongChoices: ['', ' ']).isBlank, isTrue);
      expect(const ManualQuestion(explanation: 'x').isBlank, isFalse);
      expect(design.isBlank, isFalse);
    });

    test('toQuestion and fromQuestion round-trip every type', () {
      final stored = design
          .copyWith(explanation: ' You type with it. ')
          .toQuestion('m-q1');
      expect(stored.id, 'm-q1');
      expect(stored.prompt, design.prompt);
      expect(stored.type, QuestionType.multipleChoice);
      expect(stored.options, design.options);
      expect(stored.correctIndex, 2);
      expect(stored.explanation, 'You type with it.');
      expect(design.toQuestion('x').explanation, isNull);

      for (final q in [
        design,
        const ManualQuestion(
          type: QuestionType.trueOrFalse,
          prompt: 'S',
          isTrue: false,
          explanation: 'E',
        ),
        const ManualQuestion(
          type: QuestionType.identification,
          prompt: 'P',
          answer: 'CPU',
        ),
        const ManualQuestion(
          type: QuestionType.fillInTheBlanks,
          prompt: 'A ____ b',
          answer: 'x',
        ),
      ]) {
        final back = ManualQuestion.fromQuestion(q.toQuestion('id'));
        expect(back.type, q.type);
        expect(back.prompt, q.prompt);
        expect(back.isTrue, q.isTrue);
        expect(back.explanation, q.explanation);
        expect(back.options, q.options);
        expect(back.correctIndex, q.correctIndex);
      }
      expect(
        ManualQuestion.fromQuestion(design.toQuestion('id')).filledWrongChoices,
        ['Monitor', 'Printer', 'Speaker'],
      );
    });

    test('code (D-50) goes to the quiz question and back; blank code is '
        'none', () {
      final withCode = design.copyWith(
        code: 'print(1)',
        codeLanguage: 'python',
      );
      expect(withCode.isBlank, isFalse);
      expect(const ManualQuestion(code: 'x').isBlank, isFalse);
      final stored = withCode.toQuestion('id');
      expect((stored.code, stored.codeLanguage), ('print(1)', 'python'));
      final back = ManualQuestion.fromQuestion(stored);
      expect((back.code, back.codeLanguage), ('print(1)', 'python'));
      final blank = design.copyWith(code: '  ', codeLanguage: 'python');
      final none = blank.toQuestion('id');
      expect((none.code, none.codeLanguage), (null, null));
    });

    test('copyWith keeps what it is not given', () {
      final c = design.copyWith(prompt: 'P');
      expect([c.prompt, c.answer], ['P', 'Keyboard']);
      expect(c.wrongChoices, design.wrongChoices);
      expect((c.type, c.isTrue, c.explanation), (design.type, true, ''));
    });
  });

  group('ManualQuizDraft', () {
    const q1 = ManualQuestion(prompt: 'P1', answer: 'A', wrongChoices: ['B']);
    const q2 = ManualQuestion(type: QuestionType.trueOrFalse, prompt: 'P2');
    const draft = ManualQuizDraft(title: 'Practice', questions: [q1, q2]);

    test('complete with a title and only playable questions', () {
      expect(draft.isComplete, isTrue);
      expect(const ManualQuizDraft().isComplete, isFalse);
      expect(draft.copyWith(title: ' ').isComplete, isFalse);
      expect(draft.copyWith(questions: []).isComplete, isFalse);
      expect(
        draft.copyWith(questions: [q1, const ManualQuestion()]).isComplete,
        isFalse,
      );
      expect(ManualQuizDraft.maxQuestions, 50);
    });

    test('missing lists what is still needed, in page order', () {
      expect(draft.missing, isEmpty);
      expect(const ManualQuizDraft().missing, [
        ManualQuizDraftField.title,
        ManualQuizDraftField.questions,
      ]);
      expect(draft.copyWith(questions: [q1, const ManualQuestion()]).missing, [
        ManualQuizDraftField.unfinished,
      ]);
    });

    test('types and stored questions follow the order', () {
      expect(draft.types, {
        QuestionType.multipleChoice,
        QuestionType.trueOrFalse,
      });
      final stored = draft.toQuestions('manual-3');
      expect([for (final q in stored) q.id], ['manual-3-q1', 'manual-3-q2']);
      expect(stored.last.type, QuestionType.trueOrFalse);
    });
  });
}
