import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/class_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/create/application/quiz_draft_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

class _NoClasses implements ClassRepository {
  @override
  Future<List<StudyClass>> fetchClasses() =>
      throw const RepositoryException('classes');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container({
  FakeConfig config = FakeConfig.instant,
  List<Override> overrides = const [],
}) {
  final container = ProviderContainer(
    overrides: [fakeConfigProvider.overrideWithValue(config), ...overrides],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  return container;
}

StudyMaterial _reviewer(String id, {String? classId, int? week}) =>
    StudyMaterial(
      id: id,
      classId: classId,
      title: id,
      week: week,
      kind: MaterialKind.reviewer,
      source: MaterialSource.pdf,
      createdAt: DateTime(2026),
    );

void main() {
  group('quizSourcesProvider', () {
    test('lists the reviewers, the weekly ones first', () async {
      final c = _container();
      c.listen(quizSourcesProvider, (_, _) {});
      final sources = await c.read(quizSourcesProvider.future);
      expect(sources.take(4).map((s) => s.title), [
        'Week 1: Computer Basics',
        'Week 2: Number Systems',
        'Week 3: Hardware',
        'Week 4: Software',
      ]);
      expect(sources.first.classLine, 'ITE13 · Introduction to Computing');
      expect(sources.first.quizTitle, 'Week 1: Computer Basics Quiz');
      expect(
        sources.every((s) => s.material.kind == MaterialKind.reviewer),
        isTrue,
      );
    });

    test('classes that fail to load only drop their line', () async {
      final c = _container(
        overrides: [classRepositoryProvider.overrideWithValue(_NoClasses())],
      );
      c.listen(quizSourcesProvider, (_, _) {});
      final sources = await c.read(quizSourcesProvider.future);
      expect(sources, isNotEmpty);
      expect(sources.first.studyClass, isNull);
      expect(sources.first.classLine, isEmpty);
    });

    test('failing materials fail it', () async {
      final c = _container(
        config: const FakeConfig(
          scenario: FakeScenario.error,
          latency: Duration.zero,
        ),
      );
      c.listen(quizSourcesProvider, (_, _) {});
      await expectLater(
        c.read(quizSourcesProvider.future),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  test('sortedSources: class order, then week, the rest last', () {
    final sorted = sortedSources(
      [
        _reviewer('none'),
        _reviewer('b1', classId: 'b', week: 1),
        _reviewer('a2', classId: 'a', week: 2),
        _reviewer('x1', classId: 'x', week: 1),
        _reviewer('a1', classId: 'a', week: 1),
      ],
      ['a', 'b'],
    );
    expect(sorted.map((m) => m.id), ['a1', 'a2', 'b1', 'x1', 'none']);
  });

  group('QuizDraftController', () {
    late ProviderContainer c;
    QuizDraft draft() => c.read(quizDraftProvider);
    QuizDraftController controller() => c.read(quizDraftProvider.notifier);
    final one = QuizSource(material: _reviewer('one', week: 1));
    final two = QuizSource(material: _reviewer('two', week: 2));

    setUp(() {
      c = _container();
      c.listen(quizDraftProvider, (_, _) {});
    });

    test('starts as the design has it', () {
      final setup = draft().setup;
      expect(setup.questionCount, 10);
      expect(setup.difficulty, Difficulty.mixed);
      expect(setup.questionTypes, {
        QuestionType.multipleChoice,
        QuestionType.fillInTheBlanks,
      });
      expect(setup.showExplanations, isTrue);
      expect(setup.shuffle, isTrue);
      expect(quizTalonCost, 2);
    });

    test('the first source is chosen until one is picked', () {
      expect(draft().sourceIn([one, two]), one);
      expect(draft().sourceIn([]), isNull);
      controller().selectSource('two');
      expect(draft().sourceIn([one, two]), two);
      controller().selectSource('gone');
      expect(draft().sourceIn([one, two]), one);
    });

    test('the title follows the source until it is edited', () {
      expect(draft().titleFor(one), 'Week 1: one Quiz');
      expect(draft().titleFor(two), 'Week 2: two Quiz');
      controller().setTitle('  My quiz ');
      expect(draft().titleFor(two), 'My quiz');
      controller().setTitle('   ');
      expect(draft().titleFor(two), 'Week 2: two Quiz', reason: 'blank');
      expect(draft().titleFor(null), '');
    });

    test('resolve fills in the source and the title', () {
      controller().setQuestionCount(20);
      final setup = draft().resolve(two);
      expect(setup.sourceMaterialId, 'two');
      expect(setup.title, 'Week 2: two Quiz');
      expect(setup.questionCount, 20);
    });

    test('keeps every choice', () {
      controller()
        ..setDifficulty(Difficulty.hard)
        ..setShowExplanations(false)
        ..setShuffle(false)
        ..toggleType(QuestionType.identification);
      final setup = draft().setup;
      expect(setup.difficulty, Difficulty.hard);
      expect(setup.showExplanations, isFalse);
      expect(setup.shuffle, isFalse);
      expect(setup.questionTypes, contains(QuestionType.identification));
    });

    test('the last question type stays', () {
      controller()
        ..toggleType(QuestionType.multipleChoice)
        ..toggleType(QuestionType.fillInTheBlanks);
      expect(draft().setup.questionTypes, {QuestionType.fillInTheBlanks});
    });

    test('a wizard that was left starts fresh', () async {
      final fresh = _container();
      final sub = fresh.listen(quizDraftProvider, (_, _) {});
      fresh.read(quizDraftProvider.notifier).setQuestionCount(5);
      sub.close();
      await pumpEventQueue();
      expect(fresh.read(quizDraftProvider).setup.questionCount, 10);
    });
  });
}
