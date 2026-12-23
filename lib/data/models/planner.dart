/// The study planner (v2 Account and planning, AP6–AP8, AP12): the exams and
/// quizzes a student adds, task deadlines, group projects, and the
/// day-by-day plan the app builds from them.
library;

/// What kind of test an exam is (AP7 "Type").
enum ExamType {
  quiz('Quiz'),
  longQuiz('Long quiz'),
  midterm('Midterm'),
  finals('Finals'),
  boardExam('Board exam');

  const ExamType(this.label);

  final String label;

  /// Midterms, finals and board exams. The planner's focus card follows the
  /// soonest of these (AP6), and only their plans end with a mock exam.
  bool get isMajor => switch (this) {
    midterm || finals || boardExam => true,
    quiz || longQuiz => false,
  };
}

/// The daily study nudge rings at 7:00 PM ("A short session every day at
/// 7:00 PM", AP7), the Evening time of the 10.6 reminders (D-25).
const dailyNudgeTime = (hour: 19, minute: 0);

/// When a reminder rings before an exam (AP7 "Remind me").
enum ExamReminder {
  weekBefore('1 week before', 7),
  threeDaysBefore('3 days before', 3),
  dayBefore('1 day before', 1),
  morningOf('Morning of', 0);

  const ExamReminder(this.label, this.daysBefore);

  /// "3 days before".
  final String label;
  final int daysBefore;

  /// Only the morning-of reminder shows its time on the plan ("Tue, Oct 14,
  /// 6:30 AM · morning of", AP8); the others show the day.
  bool get showsTime => this == morningOf;

  /// When this reminder rings for an exam at [startsAt]. Days-before
  /// reminders ring at the nudge time ([dailyNudgeTime], provisional: AP8
  /// shows only their day). The morning-of one rings at 6:30 AM, or an hour
  /// before an exam that starts by then.
  DateTime ringsAt(DateTime startsAt) {
    final day = DateTime(startsAt.year, startsAt.month, startsAt.day);
    if (this == morningOf) {
      final morning = DateTime(day.year, day.month, day.day, 6, 30);
      return morning.isBefore(startsAt)
          ? morning
          : startsAt.subtract(const Duration(hours: 1));
    }
    return DateTime(
      day.year,
      day.month,
      day.day - daysBefore,
      dailyNudgeTime.hour,
      dailyNudgeTime.minute,
    );
  }
}

/// A subject the student can plan for, with the topics its reviewers cover
/// (AP7 "Subject" and "Topics covered").
final class PlanSubject {
  const PlanSubject({
    required this.id,
    required this.name,
    required this.shortName,
    this.topics = const [],
    this.classId,
  });

  final String id;

  /// "Data Structures": the chips (AP7) and "until your Data Structures
  /// midterm" (AP8).
  final String name;

  /// "DS": exam titles ("DS Midterm", AP12) and "ITE 13 mastery" (AP10).
  final String shortName;

  /// "Arrays", "Linked lists", …, in syllabus order.
  final List<String> topics;

  /// The class this subject is, when the student is in it.
  final String? classId;

  PlanSubject copyWith({
    String? id,
    String? name,
    String? shortName,
    List<String>? topics,
    String? classId,
  }) => PlanSubject(
    id: id ?? this.id,
    name: name ?? this.name,
    shortName: shortName ?? this.shortName,
    topics: topics ?? this.topics,
    classId: classId ?? this.classId,
  );
}

/// The kinds of things on the planner, as AP12's filter chips name them.
enum PlannerKind {
  exam('Exams'),
  project('Projects'),
  task('Tasks');

  const PlannerKind(this.label);

  final String label;
}

/// Something on the planner with a date: an exam, a task deadline or a
/// group project (AP6 "Upcoming", AP12).
sealed class PlannerItem {
  const PlannerItem({
    required this.id,
    required this.title,
    required this.dueAt,
    this.subjectId,
  });

  final String id;
  final String title;

  /// When the exam starts or the work is due.
  final DateTime dueAt;

  /// The [PlanSubject] it belongs to.
  final String? subjectId;

  PlannerKind get kind;
}

/// An exam or quiz (AP6 focus card, AP7, AP8; "DS Midterm", AP12).
final class PlannedExam extends PlannerItem {
  const PlannedExam({
    required super.id,
    required super.title,
    required super.dueAt,
    required String super.subjectId,
    required this.type,
    this.topics = const [],
    this.reminders = const [],
    this.dailyNudge = false,
    this.readiness = 0,
    this.topicsToReview = const [],
  });

  /// "Readiness … Goal: 80%" (AP8).
  static const readinessGoal = 0.8;

  final ExamType type;

  /// The topics it covers, in syllabus order ("Arrays", "Linked lists", …).
  final List<String> topics;

  /// The reminders chosen on AP7, earliest first.
  final List<ExamReminder> reminders;

  /// Whether the daily study nudge is on ("Daily study nudge", AP7).
  final bool dailyNudge;

  /// 0..1 from the quiz results in [topics] ("62% ready", AP12).
  final double readiness;

  /// The topics still below the review line, in syllabus order ("3 topics
  /// to review (Trees, Graphs, Hashing)", AP11).
  final List<String> topicsToReview;

  @override
  PlannerKind get kind => PlannerKind.exam;

  DateTime get startsAt => dueAt;

  /// The day before the exam: "Goal: 80% by Mon, Oct 13" (AP8).
  DateTime get goalBy => DateTime(dueAt.year, dueAt.month, dueAt.day - 1);

  /// When each chosen reminder rings, earliest first ("Sat, Oct 11 · 3 days
  /// before", AP8).
  List<({ExamReminder reminder, DateTime at})> get reminderSchedule {
    final schedule = [
      for (final reminder in reminders)
        (reminder: reminder, at: reminder.ringsAt(dueAt)),
    ]..sort((a, b) => a.at.compareTo(b.at));
    return schedule;
  }

  PlannedExam copyWith({
    String? id,
    String? title,
    DateTime? dueAt,
    String? subjectId,
    ExamType? type,
    List<String>? topics,
    List<ExamReminder>? reminders,
    bool? dailyNudge,
    double? readiness,
    List<String>? topicsToReview,
  }) => PlannedExam(
    id: id ?? this.id,
    title: title ?? this.title,
    dueAt: dueAt ?? this.dueAt,
    subjectId: subjectId ?? this.subjectId!,
    type: type ?? this.type,
    topics: topics ?? this.topics,
    reminders: reminders ?? this.reminders,
    dailyNudge: dailyNudge ?? this.dailyNudge,
    readiness: readiness ?? this.readiness,
    topicsToReview: topicsToReview ?? this.topicsToReview,
  );
}

/// A task deadline with a checkbox: "ITE 13 Lab report", "Due Fri, Oct 10 ·
/// 11:59 PM" (AP12).
final class PlannedTask extends PlannerItem {
  const PlannedTask({
    required super.id,
    required super.title,
    required super.dueAt,
    super.subjectId,
    this.allDay = false,
    this.done = false,
  });

  /// Due on a day rather than at a time ("Due Sat, Oct 11", AP12).
  final bool allDay;
  final bool done;

  @override
  PlannerKind get kind => PlannerKind.task;

  PlannedTask copyWith({
    String? id,
    String? title,
    DateTime? dueAt,
    String? subjectId,
    bool? allDay,
    bool? done,
  }) => PlannedTask(
    id: id ?? this.id,
    title: title ?? this.title,
    dueAt: dueAt ?? this.dueAt,
    subjectId: subjectId ?? this.subjectId,
    allDay: allDay ?? this.allDay,
    done: done ?? this.done,
  );
}

/// One task of a group project: "ER diagram", "Ara" (AP12).
final class ProjectTask {
  const ProjectTask({
    required this.id,
    required this.title,
    required this.assignee,
    this.done = false,
  });

  /// The [assignee] of the student's own tasks.
  static const you = 'You';

  final String id;
  final String title;

  /// A first name, or [you].
  final String assignee;
  final bool done;

  ProjectTask copyWith({
    String? id,
    String? title,
    String? assignee,
    bool? done,
  }) => ProjectTask(
    id: id ?? this.id,
    title: title ?? this.title,
    assignee: assignee ?? this.assignee,
    done: done ?? this.done,
  );
}

/// A group project: "Library system (ITE 13)", "Oct 17", "Milestone 2 · 3 of
/// 5 tasks" (AP12).
final class PlannedProject extends PlannerItem {
  const PlannedProject({
    required super.id,
    required super.title,
    required super.dueAt,
    super.subjectId,
    this.members = const [],
    this.milestone = '',
    this.tasks = const [],
  });

  /// First names of the group, the student as [ProjectTask.you].
  final List<String> members;

  /// "Milestone 2".
  final String milestone;

  /// The milestone's tasks, in order.
  final List<ProjectTask> tasks;

  @override
  PlannerKind get kind => PlannerKind.project;

  int get tasksDone => tasks.where((t) => t.done).length;

  /// 0..1; 0 without tasks ("60%").
  double get fraction => tasks.isEmpty ? 0 : tasksDone / tasks.length;

  PlannedProject copyWith({
    String? id,
    String? title,
    DateTime? dueAt,
    String? subjectId,
    List<String>? members,
    String? milestone,
    List<ProjectTask>? tasks,
  }) => PlannedProject(
    id: id ?? this.id,
    title: title ?? this.title,
    dueAt: dueAt ?? this.dueAt,
    subjectId: subjectId ?? this.subjectId,
    members: members ?? this.members,
    milestone: milestone ?? this.milestone,
    tasks: tasks ?? this.tasks,
  );
}

/// What a planned study task asks the student to do.
enum PlanTaskKind {
  /// "Review 12 due cards", "Spaced repetition" (AP6): a flashcard deck.
  flashcards,

  /// "Week 3: Hardware", "Read and quick quiz" (AP6): a reviewer.
  read,

  /// "Boss rematch: The Hydra", "5 due enumeration items" (AP6).
  boss,

  /// "Trees · weakest topic", "12 cards + 5 questions" (AP8): one topic.
  topic,

  /// "Hashing + mistake bank", "Fix 9 past mistakes" (AP8).
  mistakes,

  /// "Mock exam · all topics", "40 items, timed" (AP8).
  mockExam,
}

/// One study task on one day: a row of AP6's day list or of AP8's daily
/// plan.
final class PlanTask {
  const PlanTask({
    required this.id,
    required this.day,
    required this.title,
    required this.detail,
    required this.minutes,
    required this.kind,
    this.done = false,
    this.targetId,
    this.examId,
  });

  final String id;

  /// The date it is planned for (midnight).
  final DateTime day;

  /// "Review 12 due cards", "Trees · weakest topic".
  final String title;

  /// "Spaced repetition", "12 cards + 5 questions".
  final String detail;

  /// "8 min", "20 min".
  final int minutes;
  final PlanTaskKind kind;
  final bool done;

  /// What it opens: a deck id for [PlanTaskKind.flashcards], a material id
  /// for [PlanTaskKind.read].
  final String? targetId;

  /// The exam whose plan it belongs to (AP8 rows).
  final String? examId;

  PlanTask copyWith({
    String? id,
    DateTime? day,
    String? title,
    String? detail,
    int? minutes,
    PlanTaskKind? kind,
    bool? done,
    String? targetId,
    String? examId,
  }) => PlanTask(
    id: id ?? this.id,
    day: day ?? this.day,
    title: title ?? this.title,
    detail: detail ?? this.detail,
    minutes: minutes ?? this.minutes,
    kind: kind ?? this.kind,
    done: done ?? this.done,
    targetId: targetId ?? this.targetId,
    examId: examId ?? this.examId,
  );
}

/// One day of the planner's week strip and its tasks (AP6).
final class PlanDay {
  const PlanDay({required this.date, this.tasks = const []});

  /// Midnight of the day.
  final DateTime date;
  final List<PlanTask> tasks;

  List<PlanTask> get openTasks => [
    for (final task in tasks)
      if (!task.done) task,
  ];

  /// "Today · 18 min": the minutes of the tasks still open.
  int get minutesLeft => openTasks.fold(0, (sum, task) => sum + task.minutes);

  PlanDay copyWith({DateTime? date, List<PlanTask>? tasks}) =>
      PlanDay(date: date ?? this.date, tasks: tasks ?? this.tasks);
}

/// One exam's plan (AP8): the exam with its readiness and the daily study
/// sessions up to it, one per day, soonest first.
final class ExamPlan {
  const ExamPlan({required this.exam, this.sessions = const []});

  final PlannedExam exam;
  final List<PlanTask> sessions;

  ExamPlan copyWith({PlannedExam? exam, List<PlanTask>? sessions}) =>
      ExamPlan(exam: exam ?? this.exam, sessions: sessions ?? this.sessions);
}

/// What AP7 "Save and build my plan" sends.
final class ExamDraft {
  const ExamDraft({
    required this.type,
    required this.subjectId,
    required this.startsAt,
    this.topics = const [],
    this.reminders = const [],
    this.dailyNudge = false,
  });

  final ExamType type;
  final String subjectId;
  final DateTime startsAt;
  final List<String> topics;
  final List<ExamReminder> reminders;
  final bool dailyNudge;

  ExamDraft copyWith({
    ExamType? type,
    String? subjectId,
    DateTime? startsAt,
    List<String>? topics,
    List<ExamReminder>? reminders,
    bool? dailyNudge,
  }) => ExamDraft(
    type: type ?? this.type,
    subjectId: subjectId ?? this.subjectId,
    startsAt: startsAt ?? this.startsAt,
    topics: topics ?? this.topics,
    reminders: reminders ?? this.reminders,
    dailyNudge: dailyNudge ?? this.dailyNudge,
  );
}
