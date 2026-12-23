import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_study_plan_repository.dart';
import 'package:classmeet/data/fakes/samples/study_plan_samples.dart';
import 'package:classmeet/data/models/learning_progress.dart';
import 'package:classmeet/data/models/planner.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  final now = DateTime(2026, 11, 24, 19, 30);
  FakeStudyPlanRepository repo(FakeConfig config) =>
      FakeStudyPlanRepository(config, clock: () => now);

  test('daily progress matches frame 8: 3 activities remaining', () async {
    final p = await repo(FakeConfig.instant).fetchDailyProgress();
    expect(p.remaining, 3);
    expect(p.activitiesTotal, 5);
  });

  test('upcoming goals are soonest first; the first is frame 8', () async {
    final goals = await repo(FakeConfig.instant).fetchUpcoming();
    expect(goals, hasLength(2));
    final first = goals.first;
    expect(first.title, 'IT109 Midterm');
    expect(first.remaining, 3);
    expect((first.fraction * 100).round(), 67);
    expect(first.dueAt, DateTime(2026, 11, 29));
    expect(goals[1].dueAt.isAfter(first.dueAt), isTrue);
  });

  test('empty scenario plans nothing', () async {
    final r = repo(_empty);
    expect((await r.fetchDailyProgress()).activitiesTotal, 0);
    expect(await r.fetchUpcoming(), isEmpty);
  });

  test('error scenario throws', () {
    final r = repo(_error);
    expect(r.fetchDailyProgress(), throwsA(isA<RepositoryException>()));
    expect(r.fetchUpcoming(), throwsA(isA<RepositoryException>()));
  });

  group('planner', () {
    // A Thursday, like the designs' "today" (AP8, AP11).
    final thursday = DateTime(2026, 11, 26, 9, 41);
    FakeStudyPlanRepository planner([FakeConfig config = FakeConfig.instant]) =>
        FakeStudyPlanRepository(config, clock: () => thursday);

    test('subjects are AP7 chips with their topics', () async {
      final subjects = await planner().fetchSubjects();
      expect(subjects.map((s) => s.name).take(3), [
        'Data Structures',
        'ITE 13',
        'GE Math',
      ]);
      expect(subjects.first.shortName, 'DS');
      expect(subjects.first.topics, [
        'Arrays',
        'Linked lists',
        'Trees',
        'Graphs',
        'Hashing',
      ]);
    });

    test('items are soonest first and count from the clock', () async {
      final items = await planner().fetchPlannerItems();
      expect(items.map((i) => i.title), [
        'ITE 13 Lab report',
        'GE Math problem set 4',
        'DS Midterm',
        'Library system',
        'ITE 13 Midterms',
        'CSC 120 Long quiz',
      ]);
      expect(items.first.dueAt, DateTime(2026, 11, 27, 23, 59));
      expect(items.first.kind, PlannerKind.task);
      final set4 = items[1] as PlannedTask;
      expect(set4.done, isTrue);
      expect(set4.allDay, isTrue);
      // AP12: three things due this week.
      final weekEnd = DateTime(2026, 12, 3);
      expect(items.where((i) => i.dueAt.isBefore(weekEnd)), hasLength(3));
    });

    test('the DS midterm is AP8: Tuesday 8:00, 62% ready', () async {
      final items = await planner().fetchPlannerItems();
      final ds = items.whereType<PlannedExam>().first;
      expect(ds.id, dsMidtermId);
      expect(ds.startsAt, DateTime(2026, 12, 1, 8));
      expect(ds.startsAt.weekday, DateTime.tuesday);
      expect(ds.type.isMajor, isTrue);
      expect((ds.readiness * 100).round(), 62);
      expect(ds.topicsToReview, ['Trees', 'Graphs', 'Hashing']);
      expect(ds.goalBy, DateTime(2026, 11, 30));
      expect(ds.dailyNudge, isTrue);
      expect(ds.reminderSchedule.map((r) => r.at), [
        DateTime(2026, 11, 28, 19),
        DateTime(2026, 11, 30, 19),
        DateTime(2026, 12, 1, 6, 30),
      ]);
    });

    test('the group project is AP12: 3 of 5 tasks, 60%', () async {
      final items = await planner().fetchPlannerItems();
      final project = items.whereType<PlannedProject>().single;
      expect(project.milestone, 'Milestone 2');
      expect(project.tasksDone, 3);
      expect(project.tasks, hasLength(5));
      expect((project.fraction * 100).round(), 60);
      expect(project.members, contains(ProjectTask.you));
      expect(project.dueAt, DateTime(2026, 12, 4));
    });

    test(
      'the week runs Monday to Sunday with done, today and planned',
      () async {
        final week = await planner().fetchWeek(thursday);
        expect(week.map((d) => d.date.day), [23, 24, 25, 26, 27, 28, 29]);
        for (final past in week.take(3)) {
          expect(past.tasks, isNotEmpty);
          expect(past.tasks.every((t) => t.done), isTrue);
        }
        final today = week[3];
        expect(today.minutesLeft, 18);
        expect(today.openTasks.map((t) => t.title), [
          'Review 12 due cards',
          'Week 3: Hardware',
          'Boss rematch: The Hydra',
        ]);
        expect(today.openTasks.map((t) => '${t.detail} · ${t.minutes} min'), [
          'Spaced repetition · 8 min',
          'Read and quick quiz · 6 min',
          '5 due enumeration items · 4 min',
        ]);
        expect(today.openTasks[1].targetId, 'week-3');
        expect(week[4].tasks.single.title, 'Trees · weakest topic');
        expect(week[5].tasks.single.title, 'Graphs');
        expect(week[6].tasks.single.title, 'Hashing + mistake bank');
      },
    );

    test('any day finds its week', () async {
      final week = await planner().fetchWeek(DateTime(2026, 12, 6, 22));
      expect(week.first.date, DateTime(2026, 11, 30));
      expect(week.last.date, DateTime(2026, 12, 6));
      expect(week.first.tasks.single.kind, PlanTaskKind.mockExam);
    });

    test('the DS plan is AP8: four sessions before the exam', () async {
      final plan = await planner().fetchExamPlan(dsMidtermId);
      expect((plan.exam.readiness * 100).round(), 62);
      expect(plan.sessions.map((s) => s.day.day), [27, 28, 29, 30]);
      expect(plan.sessions.map((s) => s.title), [
        'Trees · weakest topic',
        'Graphs',
        'Hashing + mistake bank',
        'Mock exam · all topics',
      ]);
      expect(plan.sessions.map((s) => s.detail), [
        '12 cards + 5 questions',
        'Read recap + 8 questions',
        'Fix 9 past mistakes',
        '40 items, timed',
      ]);
      expect(plan.sessions.map((s) => s.minutes), [20, 20, 15, 40]);
      expect(plan.sessions.every((s) => s.examId == dsMidtermId), isTrue);
    });

    test('plans take the last days before the exam', () async {
      final ite13 = await planner().fetchExamPlan(ite13MidtermsId);
      expect(ite13.sessions.map((s) => s.title), [
        'Networks · weakest topic',
        'Number systems + mistake bank',
        'Mock exam · all topics',
      ]);
      expect(ite13.sessions.map((s) => s.day.day), [2, 3, 4]);

      // A long quiz gets no mock exam.
      final csc = await planner().fetchExamPlan(csc120LongQuizId);
      expect(csc.sessions.single.title, 'Arrays and strings · weakest topic');
      expect(csc.sessions.single.day, DateTime(2026, 12, 5));
    });

    test('an unknown exam throws', () {
      expect(
        planner().fetchExamPlan('nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('adding an exam builds its plan', () async {
      final r = planner();
      final exam = await r.addExam(
        ExamDraft(
          type: ExamType.finals,
          subjectId: geMathSubject,
          startsAt: DateTime(2026, 11, 30, 13),
          topics: const ['Statistics', 'Sets', 'Functions'],
          reminders: const [
            ExamReminder.morningOf,
            ExamReminder.dayBefore,
            ExamReminder.dayBefore,
          ],
          dailyNudge: true,
        ),
      );
      expect(exam.title, 'GE Math Finals');
      expect(exam.topics, ['Sets', 'Functions', 'Statistics']);
      expect(exam.reminders, [ExamReminder.dayBefore, ExamReminder.morningOf]);
      expect((exam.readiness * 100).round(), 68);
      expect(exam.topicsToReview, ['Statistics']);

      final items = await r.fetchPlannerItems();
      expect(items.map((i) => i.id), contains(exam.id));

      final plan = await r.fetchExamPlan(exam.id);
      expect(plan.sessions.map((s) => s.title), [
        'Statistics · weakest topic',
        'Mock exam · all topics',
      ]);
      expect(plan.sessions.map((s) => s.day.day), [28, 29]);
      expect(plan.sessions.last.detail, '24 items, timed');
    });

    test('adding an exam checks the subject, topics and time', () {
      final r = planner();
      ExamDraft draft({
        String subjectId = geMathSubject,
        List<String> topics = const ['Sets'],
        DateTime? startsAt,
      }) => ExamDraft(
        type: ExamType.quiz,
        subjectId: subjectId,
        startsAt: startsAt ?? DateTime(2026, 11, 28),
        topics: topics,
      );
      expect(
        r.addExam(draft(subjectId: 'nope')),
        throwsA(isA<RepositoryException>()),
      );
      expect(
        r.addExam(draft(topics: const ['Not a GE Math topic'])),
        throwsA(isA<RepositoryException>()),
      );
      expect(
        r.addExam(draft(startsAt: DateTime(2026, 11, 26, 8))),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('an exam tomorrow has no sessions; one in two days one', () async {
      final r = planner();
      final tomorrow = await r.addExam(
        ExamDraft(
          type: ExamType.midterm,
          subjectId: dataStructuresSubject,
          startsAt: DateTime(2026, 11, 27, 8),
          topics: const ['Trees'],
        ),
      );
      expect((await r.fetchExamPlan(tomorrow.id)).sessions, isEmpty);
      final soon = await r.addExam(
        ExamDraft(
          type: ExamType.midterm,
          subjectId: dataStructuresSubject,
          startsAt: DateTime(2026, 11, 28, 8),
          topics: const ['Arrays', 'Trees', 'Graphs'],
        ),
      );
      final sessions = (await r.fetchExamPlan(soon.id)).sessions;
      expect(sessions.single.title, 'Trees · weakest topic');
      expect(sessions.single.day, DateTime(2026, 11, 27));
    });

    test('tasks and project tasks tick off and back', () async {
      final r = planner();
      final task = await r.setTaskDone('task-ite13-lab-report', done: true);
      expect(task.done, isTrue);
      final items = await r.fetchPlannerItems();
      expect((items.first as PlannedTask).done, isTrue);
      await r.setTaskDone('task-ite13-lab-report', done: false);
      expect(
        ((await r.fetchPlannerItems()).first as PlannedTask).done,
        isFalse,
      );

      final project = await r.setProjectTaskDone(
        'project-library-system',
        'login-screen',
        done: true,
      );
      expect(project.tasksDone, 4);
      expect(
        (await r.fetchPlannerItems())
            .whereType<PlannedProject>()
            .single
            .tasksDone,
        4,
      );

      expect(
        r.setTaskDone('nope', done: true),
        throwsA(isA<RepositoryException>()),
      );
      expect(
        r.setProjectTaskDone('project-library-system', 'nope', done: true),
        throwsA(isA<RepositoryException>()),
      );
      expect(
        r.setProjectTaskDone('nope', 'login-screen', done: true),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('reminders: morning of an early exam rings an hour before', () {
      expect(
        ExamReminder.morningOf.ringsAt(DateTime(2026, 12, 1, 6)),
        DateTime(2026, 12, 1, 5),
      );
      expect(
        ExamReminder.weekBefore.ringsAt(DateTime(2026, 12, 1, 8)),
        DateTime(2026, 11, 24, 19),
      );
      expect(ExamReminder.morningOf.showsTime, isTrue);
      expect(ExamReminder.dayBefore.showsTime, isFalse);
    });
  });

  group('progress', () {
    final thursday = DateTime(2026, 11, 26, 9, 41);
    FakeStudyPlanRepository progress([
      FakeConfig config = FakeConfig.instant,
    ]) => FakeStudyPlanRepository(config, clock: () => thursday);

    test('semester is AP9: Week 1 48% → now 76%, seven weeks', () async {
      final p = await progress().fetchProgress(ProgressRange.semester);
      expect(p.hasData, isTrue);
      expect(p.subjectName, 'Data Structures');
      expect(p.startLabel, 'Week 1');
      expect((p.startScore * 100).round(), 48);
      expect((p.nowScore * 100).round(), 76);
      expect(p.deltaPoints, 28);
      expect(p.trend.map((t) => t.label), [
        'W1',
        'W2',
        'W3',
        'W4',
        'W5',
        'W6',
        'W7',
      ]);
      expect(p.trendUnit, 'per week');
      expect(p.highlight!.topic, 'linked lists');
      expect(
        '${p.highlight!.right} out of ${p.highlight!.outOf}',
        '4 out of 5',
      );
    });

    test('month and week ranges', () async {
      final month = await progress().fetchProgress(ProgressRange.month);
      expect(month.trend, hasLength(4));
      expect(month.trend.last.score, month.nowScore);
      final week = await progress().fetchProgress(ProgressRange.week);
      expect(week.trend, hasLength(7));
      expect(week.trend.last.label, 'Thu');
      expect(week.startLabel, 'Fri');
      expect(week.trendUnit, 'per day');
    });

    test('mastery is AP10 for ITE 13 and AP9 for DS', () async {
      final ite13 = await progress().fetchMastery(ite13Subject);
      expect(ite13.title, 'ITE 13');
      expect(ite13.topics.map((t) => (t.score * 100).round()), [
        92,
        55,
        74,
        81,
        30,
      ]);
      expect(ite13.weakTopics.map((t) => t.name), [
        'Networks',
        'Number systems',
      ]);
      expect(ite13.bestMode!.mode, 'Visual mind maps');
      expect((ite13.bestMode!.gain * 100).round(), 18);
      expect(ite13.bestMode!.quizzes, 12);

      final ds = await progress().fetchMastery(dataStructuresSubject);
      expect(ds.topics.take(3).map((t) => t.name), [
        'Arrays',
        'Linked lists',
        'Trees',
      ]);
      expect(ds.topics[2].needsReview, isTrue);
      expect(ds.topics[1].needsReview, isFalse);
      expect(
        progress().fetchMastery('nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('the recap is AP11 for the last seven days', () async {
      final recap = await progress().fetchWeeklyRecap();
      expect(recap.start, DateTime(2026, 11, 20));
      expect(recap.end, DateTime(2026, 11, 26));
      expect(recap.hasActivity, isTrue);
      expect(recap.studyMinutes, 220);
      expect(recap.questions, 186);
      expect((recap.accuracy * 100).round(), 78);
      expect(recap.improvement!.topic, 'Linked lists');
      expect(recap.improvement!.mistakesFixed, 9);
      expect(recap.helped!.materialTitle, 'DS Week 6 Reviewer');
      expect(recap.helped!.classmates, 12);
    });
  });

  group('empty scenario', () {
    final thursday = DateTime(2026, 11, 26, 9, 41);
    FakeStudyPlanRepository fresh() =>
        FakeStudyPlanRepository(_empty, clock: () => thursday);

    test('a new student has nothing planned but keeps the subjects', () async {
      final r = fresh();
      expect(await r.fetchPlannerItems(), isEmpty);
      expect(await r.fetchSubjects(), isNotEmpty);
      final week = await r.fetchWeek(thursday);
      expect(week, hasLength(7));
      expect(week.every((d) => d.tasks.isEmpty), isTrue);
      expect((await r.fetchProgress(ProgressRange.semester)).hasData, isFalse);
      expect((await r.fetchWeeklyRecap()).hasActivity, isFalse);
      final ds = await r.fetchMastery(dataStructuresSubject);
      expect(ds.topics.every((t) => t.score == 0), isTrue);
      expect(ds.bestMode, isNull);
    });

    test('a first exam still gets a plan, without the mistake bank', () async {
      final r = fresh();
      final exam = await r.addExam(
        ExamDraft(
          type: ExamType.midterm,
          subjectId: dataStructuresSubject,
          startsAt: DateTime(2026, 12, 1, 8),
          topics: const ['Arrays', 'Trees', 'Graphs'],
        ),
      );
      expect(exam.readiness, 0);
      expect(exam.topicsToReview, ['Arrays', 'Trees', 'Graphs']);
      final plan = await r.fetchExamPlan(exam.id);
      expect(plan.sessions.map((s) => s.title), [
        'Arrays · weakest topic',
        'Trees',
        'Graphs',
        'Mock exam · all topics',
      ]);
      expect((await r.fetchPlannerItems()).single.id, exam.id);
    });
  });

  test('error scenario throws everywhere', () {
    final r = repo(_error);
    final matcher = throwsA(isA<RepositoryException>());
    expect(r.fetchSubjects(), matcher);
    expect(r.fetchPlannerItems(), matcher);
    expect(r.fetchWeek(now), matcher);
    expect(r.fetchExamPlan(dsMidtermId), matcher);
    expect(
      r.addExam(
        ExamDraft(
          type: ExamType.quiz,
          subjectId: geMathSubject,
          startsAt: DateTime(2026, 12, 2),
          topics: const ['Sets'],
        ),
      ),
      matcher,
    );
    expect(r.setTaskDone('task-ite13-lab-report', done: true), matcher);
    expect(
      r.setProjectTaskDone(
        'project-library-system',
        'login-screen',
        done: true,
      ),
      matcher,
    );
    expect(r.fetchProgress(ProgressRange.week), matcher);
    expect(r.fetchMastery(ite13Subject), matcher);
    expect(r.fetchWeeklyRecap(), matcher);
  });
}
