import '../models/learning_progress.dart';
import '../models/planner.dart';
import '../models/study_plan.dart';
import '../repositories/repository_exception.dart';
import '../repositories/study_plan_repository.dart';
import 'fake_config.dart';
import 'fake_study_log.dart';
import 'live_progress.dart';
import 'samples/study_plan_samples.dart';

/// In-memory [StudyPlanRepository]. Dates count from the clock, so "In 5
/// days" stays true whenever the app runs.
///
/// The empty scenario is a new student: nothing planned, no deadlines, no
/// quiz results (every topic at 0%). The subjects stay, so a first exam can
/// still be added, and an added exam gets its plan.
///
/// An exam's plan is built when it is read: one session a day on the days
/// before it, the weakest topics first (the last one with the mistake bank),
/// and a mock exam on the eve of a midterm, finals or board exam (AP8).
class FakeStudyPlanRepository implements StudyPlanRepository {
  FakeStudyPlanRepository(
    this._config, {
    DateTime Function()? clock,
    FakeStudyLog? log,
  }) : _clock = clock ?? DateTime.now,
       _log = log ?? FakeStudyLog();

  final FakeConfig _config;
  final DateTime Function() _clock;

  /// What the student answered while the app runs: it moves the mastery,
  /// progress and weekly recap (D-46, `live_progress.dart`).
  final FakeStudyLog _log;

  late final List<PlannerItem> _items = _config.isEmpty
      ? []
      : plannerItemSamples(_clock());
  var _added = 0;

  DateTime get _today {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  List<PlanTask> get _todayTasks =>
      _config.isEmpty ? const [] : todayPlanTasks(_clock());

  int get _mistakes => _config.isEmpty ? 0 : planMistakeCount;

  @override
  Future<DailyProgress> fetchDailyProgress() =>
      _config.answer('fetchDailyProgress', () {
        final tasks = _todayTasks;
        return DailyProgress(
          activitiesDone: tasks.where((t) => t.done).length,
          activitiesTotal: tasks.length,
        );
      });

  @override
  Future<List<PlanGoal>> fetchUpcoming() =>
      _config.answerList('fetchUpcoming', () => planGoalSamples(_clock()));

  // Planner -----------------------------------------------------------------

  @override
  Future<List<PlanSubject>> fetchSubjects() =>
      _config.answer('fetchSubjects', () => List.of(planSubjects));

  @override
  Future<List<PlannerItem>> fetchPlannerItems() =>
      _config.answer('fetchPlannerItems', _sortedItems);

  @override
  Future<List<PlanDay>> fetchWeek(DateTime day) =>
      _config.answer('fetchWeek', () {
        final monday = DateTime(day.year, day.month, day.day - day.weekday + 1);
        final sessions = [
          for (final item in _sortedItems())
            if (item is PlannedExam) ..._sessionsOf(item),
        ];
        return [
          for (var i = 0; i < 7; i++)
            _day(DateTime(monday.year, monday.month, monday.day + i), sessions),
        ];
      });

  @override
  Future<ExamPlan> fetchExamPlan(String examId) =>
      _config.answer('fetchExamPlan', () {
        final exam = _withReadiness(_exam(examId));
        return ExamPlan(exam: exam, sessions: _sessionsOf(exam));
      });

  @override
  Future<PlannedExam> addExam(ExamDraft draft) => _config.answer('addExam', () {
    final subject = _subject(draft.subjectId);
    final topics = [
      for (final topic in subject.topics)
        if (draft.topics.contains(topic)) topic,
    ];
    if (topics.isEmpty) {
      throw const RepositoryException('Pick at least one topic');
    }
    if (!draft.startsAt.isAfter(_clock())) {
      throw const RepositoryException('Pick a time that is still ahead');
    }
    final exam = PlannedExam(
      id: 'exam-added-${++_added}',
      title: '${subject.shortName} ${draft.type.label}',
      subjectId: subject.id,
      type: draft.type,
      dueAt: draft.startsAt,
      topics: topics,
      reminders: draft.reminders.toSet().toList()
        ..sort((a, b) => a.index.compareTo(b.index)),
      dailyNudge: draft.dailyNudge,
    );
    _items.add(exam);
    return _withReadiness(exam);
  });

  @override
  Future<PlannedTask> setTaskDone(String taskId, {required bool done}) =>
      _config.answer('setTaskDone', () {
        final i = _items.indexWhere((t) => t is PlannedTask && t.id == taskId);
        if (i < 0) throw RepositoryException('Unknown task: $taskId');
        final task = (_items[i] as PlannedTask).copyWith(done: done);
        _items[i] = task;
        return task;
      });

  @override
  Future<PlannedProject> setProjectTaskDone(
    String projectId,
    String taskId, {
    required bool done,
  }) => _config.answer('setProjectTaskDone', () {
    final i = _items.indexWhere(
      (p) => p is PlannedProject && p.id == projectId,
    );
    if (i < 0) throw RepositoryException('Unknown project: $projectId');
    final project = _items[i] as PlannedProject;
    if (!project.tasks.any((t) => t.id == taskId)) {
      throw RepositoryException('Unknown project task: $taskId');
    }
    final updated = project.copyWith(
      tasks: [
        for (final t in project.tasks)
          t.id == taskId ? t.copyWith(done: done) : t,
      ],
    );
    _items[i] = updated;
    return updated;
  });

  // Progress ----------------------------------------------------------------

  @override
  Future<LearningProgress> fetchProgress(ProgressRange range) => _config.answer(
    'fetchProgress',
    () => _liveProgress(progressSample(range, _clock())),
    empty: () => _liveProgress(LearningProgress(range: range)),
  );

  LearningProgress _liveProgress(LearningProgress base) => liveProgress(
    base,
    _log.answers,
    planSubjects,
    now: _clock(),
    startOf: (subject) =>
        _config.isEmpty ? 0 : _meanOf(_baseMastery(subject.id)),
  );

  static double _meanOf(SubjectMastery m) => m.topics.isEmpty
      ? 0
      : m.topics.map((t) => t.score).reduce((a, b) => a + b) / m.topics.length;

  @override
  Future<SubjectMastery> fetchMastery(String subjectId) =>
      _config.answer('fetchMastery', () => _mastery(subjectId));

  @override
  Future<WeeklyRecap> fetchWeeklyRecap() => _config.answer(
    'fetchWeeklyRecap',
    () => liveRecap(weeklyRecapSample(_clock()), _log.answers, _log.finished),
    empty: () {
      final today = _today;
      return liveRecap(
        WeeklyRecap(
          start: DateTime(today.year, today.month, today.day - 6),
          end: today,
        ),
        _log.answers,
        _log.finished,
      );
    },
  );

  // Helpers -----------------------------------------------------------------

  List<PlannerItem> _sortedItems() => [
    for (final item in _items)
      item is PlannedExam ? _withReadiness(item) : item,
  ]..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  PlanSubject _subject(String subjectId) {
    for (final subject in planSubjects) {
      if (subject.id == subjectId) return subject;
    }
    throw RepositoryException('Unknown subject: $subjectId');
  }

  PlannedExam _exam(String examId) {
    for (final item in _items) {
      if (item is PlannedExam && item.id == examId) return item;
    }
    throw RepositoryException('Unknown exam: $examId');
  }

  /// The mastery moved by the student's answers in the subject's class.
  SubjectMastery _mastery(String subjectId) => liveMastery(
    _baseMastery(subjectId),
    _subject(subjectId),
    answersOf(_subject(subjectId), _log.answers, planSubjects),
    hasBase: !_config.isEmpty && subjectMasterySamples.containsKey(subjectId),
  );

  /// The sample mastery, or every topic at 0% in the empty scenario.
  SubjectMastery _baseMastery(String subjectId) {
    final subject = _subject(subjectId);
    final sample = subjectMasterySamples[subjectId];
    if (_config.isEmpty || sample == null) {
      return SubjectMastery(
        subjectId: subject.id,
        title: subject.shortName,
        topics: [for (final name in subject.topics) TopicMastery(name: name)],
      );
    }
    return sample;
  }

  /// The exam with its readiness: the mean mastery of its topics.
  PlannedExam _withReadiness(PlannedExam exam) {
    final mastery = _mastery(exam.subjectId!);
    final scores = [for (final topic in exam.topics) mastery.scoreOf(topic)];
    return exam.copyWith(
      readiness: scores.isEmpty
          ? 0
          : scores.reduce((a, b) => a + b) / scores.length,
      topicsToReview: [
        for (final topic in exam.topics)
          if (mastery.scoreOf(topic) < TopicMastery.reviewBelow) topic,
      ],
    );
  }

  PlanDay _day(DateTime date, List<PlanTask> sessions) {
    final today = _today;
    final List<PlanTask> tasks;
    if (date.isBefore(today)) {
      tasks = _config.isEmpty ? const [] : pastPlanTasks(date);
    } else if (date == today) {
      tasks = _todayTasks;
    } else {
      tasks = [
        for (final s in sessions)
          if (s.day == date) s,
      ];
    }
    return PlanDay(date: date, tasks: tasks);
  }

  /// One session a day on the last days before the exam (none on or after
  /// the exam's eve when it is tomorrow or sooner): the topics below the
  /// review line weakest first (all its topics when none are), the last one
  /// with the mistake bank, then a mock exam on the eve of a major exam.
  List<PlanTask> _sessionsOf(PlannedExam exam) {
    final today = _today;
    final examDay = DateTime(exam.dueAt.year, exam.dueAt.month, exam.dueAt.day);
    final days =
        DateTime.utc(
          examDay.year,
          examDay.month,
          examDay.day,
        ).difference(DateTime.utc(today.year, today.month, today.day)).inDays -
        1;
    if (days <= 0) return const [];

    final mastery = _mastery(exam.subjectId!);
    final order = [...exam.topics];
    int byScore(String a, String b) {
      final c = mastery.scoreOf(a).compareTo(mastery.scoreOf(b));
      return c != 0 ? c : order.indexOf(a).compareTo(order.indexOf(b));
    }

    var topics = [
      for (final topic in exam.topics)
        if (mastery.scoreOf(topic) < TopicMastery.reviewBelow) topic,
    ];
    if (topics.isEmpty) topics = [...exam.topics];
    topics.sort(byScore);

    final mock = exam.type.isMajor && days >= 2;
    topics = topics.take(days - (mock ? 1 : 0)).toList();
    final count = topics.length + (mock ? 1 : 0);
    DateTime dayOf(int k) =>
        DateTime(examDay.year, examDay.month, examDay.day - (count - k));

    final sessions = <PlanTask>[];
    for (var k = 0; k < topics.length; k++) {
      final topic = topics[k];
      final withMistakes =
          k == topics.length - 1 && topics.length >= 2 && _mistakes > 0;
      sessions.add(
        PlanTask(
          id: '${exam.id}-$k',
          day: dayOf(k),
          title: withMistakes
              ? '$topic + mistake bank'
              : k == 0
              ? '$topic · weakest topic'
              : topic,
          detail: withMistakes
              ? 'Fix $_mistakes past mistakes'
              : k == 0
              ? '12 cards + 5 questions'
              : 'Read recap + 8 questions',
          minutes: withMistakes ? 15 : 20,
          kind: withMistakes ? PlanTaskKind.mistakes : PlanTaskKind.topic,
          examId: exam.id,
        ),
      );
    }
    if (mock) {
      final items = 8 * exam.topics.length;
      sessions.add(
        PlanTask(
          id: '${exam.id}-mock',
          day: dayOf(topics.length),
          title: 'Mock exam · all topics',
          detail: '$items items, timed',
          minutes: items,
          kind: PlanTaskKind.mockExam,
          examId: exam.id,
        ),
      );
    }
    return sessions;
  }
}
