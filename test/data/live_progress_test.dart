import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_study_log.dart';
import 'package:classmeet/data/fakes/live_progress.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/fakes/samples/quiz_samples.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/data/models/learning_progress.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// D-46: what the student answers moves the planner's mastery, progress and
/// weekly recap, and their leaderboard row.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
    );
    addTearDown(container.dispose);
  });

  /// Plays [quizId] through, every answer right or every answer wrong.
  Future<int> play(String quizId, {required bool right}) async {
    final attempts = container.read(attemptRepositoryProvider);
    final questions = await container
        .read(quizRepositoryProvider)
        .fetchQuestions(quizId);
    final attempt = await attempts.startAttempt(
      quizId: quizId,
      mode: GameMode.standard,
      settings: const GameSettings(),
    );
    for (final q in questions) {
      await attempts.recordAnswer(
        attempt.id,
        AnswerRecord(
          questionId: q.id,
          chosenIndex: right ? q.correctIndex : (q.correctIndex + 1) % 2,
          isCorrect: right,
        ),
      );
    }
    await attempts.finishAttempt(attempt.id);
    return questions.length;
  }

  test('a quiz moves its topic, and wrong answers move it down', () async {
    final plan = container.read(studyPlanRepositoryProvider);
    final before = (await plan.fetchMastery(
      ite13Subject,
    )).scoreOf('Number systems');
    expect(before, 0.55);
    await play(numberSystemsQuizId, right: true);
    final up = (await plan.fetchMastery(
      ite13Subject,
    )).scoreOf('Number systems');
    expect(up, greaterThan(before));
    // Other topics stay.
    expect((await plan.fetchMastery(ite13Subject)).scoreOf('Networks'), 0.30);
    await play(numberSystemsQuizId, right: false);
    final down = (await plan.fetchMastery(
      ite13Subject,
    )).scoreOf('Number systems');
    expect(down, lessThan(up));
  });

  test('progress follows the subject practised, ending higher', () async {
    final plan = container.read(studyPlanRepositoryProvider);
    final sample = await plan.fetchProgress(ProgressRange.week);
    expect(sample.subjectId, dataStructuresSubject);
    await play(numberSystemsQuizId, right: true);
    for (final range in ProgressRange.values) {
      final live = await plan.fetchProgress(range);
      expect(live.subjectId, ite13Subject, reason: range.name);
      expect(live.subjectName, 'ITE 13');
      expect(live.trend, hasLength(range == ProgressRange.month ? 4 : 7));
      expect(live.nowScore, greaterThan(live.startScore), reason: range.name);
      expect(live.deltaPoints, greaterThan(0));
      expect(live.highlight?.topic, 'number systems');
    }
  });

  test('the weekly recap counts the new answers', () async {
    final plan = container.read(studyPlanRepositoryProvider);
    final before = await plan.fetchWeeklyRecap();
    final n = await play(numberSystemsQuizId, right: true);
    final after = await plan.fetchWeeklyRecap();
    expect(after.questions, before.questions + n);
    expect(after.accuracy, greaterThan(before.accuracy));
    expect(after.studyMinutes, greaterThanOrEqualTo(before.studyMinutes));
  });

  test('a better run lifts the student up the leaderboard', () async {
    final board = container.read(leaderboardRepositoryProvider);
    LeaderboardEntry you(List<LeaderboardEntry> rows) =>
        rows.firstWhere((e) => e.isYou);
    final before = you(await board.fetchLeaderboard(numberSystemsQuizId));
    expect((before.rank, before.percent), (4, 80));
    expect(before.name, sampleUser.nickname);

    await play(numberSystemsQuizId, right: true);
    final rows = await board.fetchLeaderboard(numberSystemsQuizId);
    final after = you(rows);
    expect(after.percent, 100);
    expect(after.rank, 1);
    expect(
      [for (final e in rows) e.rank],
      [for (var i = 1; i <= rows.length; i++) i],
    );
    // A worse run later keeps the best.
    await play(numberSystemsQuizId, right: false);
    expect(you(await board.fetchLeaderboard(numberSystemsQuizId)).percent, 100);
    // Another quiz is untouched.
    expect(you(await board.fetchLeaderboard(sampleQuizId)).percent, 80);
  });

  test('the row shows the name the ranking choice picks', () async {
    final profile = container.read(profileRepositoryProvider);
    final board = container.read(leaderboardRepositoryProvider);
    await profile.saveRankingVisibility(RankingVisibility.displayName);
    var row = (await board.fetchLeaderboard(
      sampleQuizId,
    )).firstWhere((e) => e.isYou);
    expect(
      (row.name, row.visibility),
      (sampleUser.username, RankingVisibility.displayName),
    );
    await profile.saveRankingVisibility(RankingVisibility.anonymous);
    row = (await board.fetchLeaderboard(
      sampleQuizId,
    )).firstWhere((e) => e.isYou);
    expect(row.visibility, RankingVisibility.anonymous);
  });

  group('topicOf', () {
    final ite13 = planSubjects.firstWhere((s) => s.id == ite13Subject);
    LoggedAnswer answer(String title, {String? topic}) => LoggedAnswer(
      at: DateTime(2026, 12, 22),
      quizId: 'q',
      quizTitle: title,
      classCode: 'ITE13',
      questionId: 'x',
      correct: true,
      topic: topic,
    );

    test('reads the quiz title, an alias or the question topic', () {
      expect(
        topicOf(answer('Week 2: Number Systems Quiz'), ite13),
        'Number systems',
      );
      expect(topicOf(answer('Networking Basics Quiz'), ite13), 'Networks');
      expect(
        topicOf(answer('Intro to Computing Quiz'), ite13),
        'Computer basics',
      );
      expect(topicOf(answer('Quiz 4', topic: 'Software'), ite13), 'Software');
      expect(topicOf(answer('Quiz 4: Normalization'), ite13), isNull);
    });

    test('the class code finds its subject', () {
      expect(subjectOfClass('ITE13', planSubjects)?.id, ite13Subject);
      expect(subjectOfClass('NOPE', planSubjects), isNull);
    });
  });
}
