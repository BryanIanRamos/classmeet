import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderContainer containerWith(FakeConfig config) {
  final container = ProviderContainer(
    overrides: [fakeConfigProvider.overrideWithValue(config)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('bound repositories serve the sample data', () async {
    final c = containerWith(FakeConfig.instant);
    expect((await c.read(walletRepositoryProvider).fetchWallet()).talons, 24);
    expect(await c.read(classRepositoryProvider).fetchClasses(), isNotEmpty);
    expect(
      await c.read(notificationRepositoryProvider).fetchNotifications(),
      isNotEmpty,
    );
    expect(await c.read(catalogRepositoryProvider).fetchSchools(), isNotEmpty);
    expect(await c.read(questRepositoryProvider).fetchQuests(), isNotEmpty);
    expect(
      (await c.read(profileRepositoryProvider).fetchProfile()).nickname,
      'Owl_4821',
    );
    expect(await c.read(authRepositoryProvider).currentUser(), isNull);
    expect(
      await c.read(searchRepositoryProvider).fetchRecentSearches(),
      isNotEmpty,
    );
    expect(
      (await c.read(studyPlanRepositoryProvider).fetchDailyProgress())
          .remaining,
      3,
    );
  });

  test('fakes take their sample times from clockProvider', () async {
    final now = DateTime(2026, 11, 24, 19, 30);
    final c = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    final goals = await c.read(studyPlanRepositoryProvider).fetchUpcoming();
    expect(goals.first.dueAt, DateTime(2026, 11, 29));
    final quests = await c.read(questRepositoryProvider).fetchQuests();
    expect(quests.first.resetsAt, DateTime(2026, 11, 25));
  });

  test('one repository instance per container, so writes persist', () async {
    final c = containerWith(FakeConfig.instant);
    expect(
      identical(
        c.read(walletRepositoryProvider),
        c.read(walletRepositoryProvider),
      ),
      isTrue,
    );
    await c.read(walletRepositoryProvider).spendTalons(1, reason: 'test');
    expect((await c.read(walletRepositoryProvider).fetchWallet()).talons, 23);
  });

  test(
    'study repositories serve week-1, and AI spends shared talons',
    () async {
      final c = containerWith(FakeConfig.instant);
      expect(
        await c.read(readerRepositoryProvider).fetchSections('week-1'),
        isNotEmpty,
      );
      expect(
        await c.read(materialRepositoryProvider).fetchRecent(),
        isNotEmpty,
      );
      expect(
        await c.read(downloadRepositoryProvider).fetchPacks(),
        hasLength(3),
      );
      expect(
        await c.read(flashcardRepositoryProvider).fetchDecks(),
        isNotEmpty,
      );

      await c
          .read(aiRepositoryProvider)
          .explain(
            materialId: 'week-1',
            text: 'A computer follows the input–process–output cycle.',
          );
      expect((await c.read(walletRepositoryProvider).fetchWallet()).talons, 23);
    },
  );

  test('play and create share the quiz, mistake and wallet fakes', () async {
    final c = containerWith(FakeConfig.instant);
    final quizzes = c.read(quizRepositoryProvider);
    final before = (await quizzes.fetchQuizzes()).length;
    final mistakesBefore =
        (await c.read(mistakeRepositoryProvider).fetchSummary()).total;

    // Generating a quiz spends 2 talons and adds it to "My quizzes".
    final jobs = await c
        .read(createRepositoryProvider)
        .generateQuiz(const QuizSetup(title: 'My quiz'))
        .toList();
    expect(jobs.last.stage, GenerationStage.done);
    expect(await quizzes.fetchQuizzes(), hasLength(before + 1));
    expect((await c.read(walletRepositoryProvider).fetchWallet()).talons, 22);

    // A wrong answer in a new attempt lands in the mistake bank.
    final attempts = c.read(attemptRepositoryProvider);
    final attempt = await attempts.startAttempt(
      quizId: 'intro-computing',
      mode: GameMode.standard,
      settings: const GameSettings(),
    );
    final question = (await quizzes.fetchQuestions('intro-computing')).last;
    await attempts.recordAnswer(
      attempt.id,
      AnswerRecord(
        questionId: question.id,
        chosenIndex: (question.correctIndex + 1) % question.options.length,
        isCorrect: false,
      ),
    );
    final summary = await c.read(mistakeRepositoryProvider).fetchSummary();
    expect(summary.total, greaterThanOrEqualTo(mistakesBefore));
    expect(
      (await c.read(mistakeRepositoryProvider).fetchMistakes()).any(
        (m) => m.questionId == question.id,
      ),
      isTrue,
    );
  });

  test('device prefs default to a fresh in-memory store per container', () {
    // `main` swaps in the shared_preferences store; tests start clean.
    final a = ProviderContainer();
    final b = ProviderContainer();
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    expect(a.read(devicePrefsProvider), isA<MemoryDevicePrefs>());
    expect(a.read(devicePrefsProvider), same(a.read(devicePrefsProvider)));
    expect(
      b.read(devicePrefsProvider),
      isNot(same(a.read(devicePrefsProvider))),
    );
  });

  test('download settings live in the device prefs', () async {
    final prefs = MemoryDevicePrefs({PrefKeys.downloadsWifiOnly: false});
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        devicePrefsProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);
    final downloads = container.read(downloadRepositoryProvider);
    expect((await downloads.fetchSettings()).wifiOnly, isFalse);
  });

  test('the empty and error scenarios reach the fakes', () async {
    final empty = containerWith(
      const FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero),
    );
    expect(await empty.read(classRepositoryProvider).fetchClasses(), isEmpty);

    final error = containerWith(
      const FakeConfig(scenario: FakeScenario.error, latency: Duration.zero),
    );
    await expectLater(
      error.read(walletRepositoryProvider).fetchWallet(),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('a new deck reaches the flashcard and material fakes', () async {
    final c = containerWith(FakeConfig.instant);
    final deck = await c
        .read(createRepositoryProvider)
        .generateFlashcards(sourceMaterialId: 'week-1');
    expect(
      (await c.read(flashcardRepositoryProvider).fetchDecks()).first.id,
      deck.id,
    );
    final material = await c
        .read(materialRepositoryProvider)
        .fetchMaterial(deck.id);
    expect(material.kind, MaterialKind.flashcards);
    expect((await c.read(walletRepositoryProvider).fetchWallet()).talons, 23);
  });
}
