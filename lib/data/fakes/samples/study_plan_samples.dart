import '../../models/learning_progress.dart';
import '../../models/planner.dart';
import '../../models/study_plan.dart';

/// Frame 8 "Coming up next": "IT109 Midterm", "3 activities left · In 5 days",
/// 67% (6 of 9 done). The second goal is // sample.
List<PlanGoal> planGoalSamples(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    PlanGoal(
      id: 'goal-it109-midterm',
      title: 'IT109 Midterm',
      dueAt: today.add(const Duration(days: 5)),
      activitiesDone: 6,
      activitiesTotal: 9,
    ),
    PlanGoal(
      id: 'goal-ite13-quiz-3',
      title: 'ITE13 Quiz 3',
      classId: 'ite13',
      dueAt: today.add(const Duration(days: 9)),
      activitiesDone: 1,
      activitiesTotal: 4,
    ),
  ];
}

// ---------------------------------------------------------------------------
// Planner (AP6–AP8, AP12). One sample world for all the frames: the designs
// set "today" on a Thursday (AP8: "5 days until … Tue, Oct 14"; AP11: the
// week "Oct 3 – Oct 9"), so every date here counts from the clock's day.

/// Subject ids.
const dataStructuresSubject = 'data-structures';
const ite13Subject = 'ite13';
const geMathSubject = 'ge-math';
const csc120Subject = 'csc120';

/// The planner's exam ids.
const dsMidtermId = 'exam-ds-midterm';
const ite13MidtermsId = 'exam-ite13-midterms';
const csc120LongQuizId = 'exam-csc120-long-quiz';

/// AP7's subject chips ("Data Structures", "ITE 13", "GE Math"), with the
/// topics their reviewers cover. DS's topics are AP7's, ITE 13's AP10's (the
/// ITE13 class reviewers, weeks 1–4, and Networks); GE Math and CSC 120 (the
/// "CSC 120 Long quiz" of AP6) are // sample.
const planSubjects = [
  PlanSubject(
    id: dataStructuresSubject,
    name: 'Data Structures',
    shortName: 'DS',
    topics: ['Arrays', 'Linked lists', 'Trees', 'Graphs', 'Hashing'],
  ),
  PlanSubject(
    id: ite13Subject,
    name: 'ITE 13',
    shortName: 'ITE 13',
    topics: [
      'Computer basics',
      'Number systems',
      'Hardware',
      'Software',
      'Networks',
    ],
    classId: 'ite13',
  ),
  PlanSubject(
    id: geMathSubject,
    name: 'GE Math',
    shortName: 'GE Math',
    topics: ['Sets', 'Logic', 'Functions', 'Statistics'],
  ),
  PlanSubject(
    id: csc120Subject,
    name: 'CSC 120',
    shortName: 'CSC 120',
    topics: ['Variables', 'Loops', 'Functions', 'Arrays and strings'],
  ),
];

/// Mastery per subject. DS: AP9's "Arrays 90%", "Linked lists 81%", "Trees
/// 45% · needs review"; Graphs and Hashing are set so the DS midterm reads
/// "62% ready" (AP8, AP12) with Trees, Graphs and Hashing to review (AP11)
/// and Trees the weakest (AP8). ITE 13: AP10. GE Math, CSC 120 and DS's
/// best mode are // sample.
const subjectMasterySamples = {
  dataStructuresSubject: SubjectMastery(
    subjectId: dataStructuresSubject,
    title: 'DS',
    topics: [
      TopicMastery(name: 'Arrays', score: 0.90),
      TopicMastery(name: 'Linked lists', score: 0.81),
      TopicMastery(name: 'Trees', score: 0.45),
      TopicMastery(name: 'Graphs', score: 0.46),
      TopicMastery(name: 'Hashing', score: 0.48),
    ],
    bestMode: StudyModeInsight(mode: 'Flashcards', gain: 0.12, quizzes: 9),
  ),
  ite13Subject: SubjectMastery(
    subjectId: ite13Subject,
    title: 'ITE 13',
    topics: [
      TopicMastery(name: 'Computer basics', score: 0.92),
      TopicMastery(name: 'Number systems', score: 0.55),
      TopicMastery(name: 'Hardware', score: 0.74),
      TopicMastery(name: 'Software', score: 0.81),
      TopicMastery(name: 'Networks', score: 0.30),
    ],
    bestMode: StudyModeInsight(
      mode: 'Visual mind maps',
      gain: 0.18,
      quizzes: 12,
    ),
  ),
  geMathSubject: SubjectMastery(
    subjectId: geMathSubject,
    title: 'GE Math',
    topics: [
      TopicMastery(name: 'Sets', score: 0.84),
      TopicMastery(name: 'Logic', score: 0.70),
      TopicMastery(name: 'Functions', score: 0.62),
      TopicMastery(name: 'Statistics', score: 0.58),
    ],
    bestMode: StudyModeInsight(
      mode: 'Practice quizzes',
      gain: 0.09,
      quizzes: 6,
    ),
  ),
  csc120Subject: SubjectMastery(
    subjectId: csc120Subject,
    title: 'CSC 120',
    topics: [
      TopicMastery(name: 'Variables', score: 0.88),
      TopicMastery(name: 'Loops', score: 0.76),
      TopicMastery(name: 'Functions', score: 0.64),
      TopicMastery(name: 'Arrays and strings', score: 0.57),
    ],
  ),
};

/// Past mistakes the plans send the student back to ("Fix 9 past mistakes",
/// AP8).
const planMistakeCount = 9;

/// The planner's exams, deadlines and project, counted from [now]'s day.
/// AP12: "ITE 13 Lab report" due tomorrow at 11:59 PM, "GE Math problem set
/// 4" (done) the day after, "DS Midterm" in 5 days at 8:00 AM (AP8), the
/// "Library system (ITE 13)" project in 8 days ("Oct 17"). AP6: "ITE 13
/// Midterms" in 9 days and the "CSC 120 Long quiz" (here after it, so that
/// AP12 has three items "This week").
List<PlannerItem> plannerItemSamples(DateTime now) {
  DateTime at(int days, [int hour = 0, int minute = 0]) =>
      DateTime(now.year, now.month, now.day + days, hour, minute);
  return [
    PlannedTask(
      id: 'task-ite13-lab-report',
      title: 'ITE 13 Lab report',
      subjectId: ite13Subject,
      dueAt: at(1, 23, 59),
    ),
    PlannedTask(
      id: 'task-ge-math-set-4',
      title: 'GE Math problem set 4',
      subjectId: geMathSubject,
      dueAt: at(2),
      allDay: true,
      done: true,
    ),
    PlannedExam(
      id: dsMidtermId,
      title: 'DS Midterm',
      subjectId: dataStructuresSubject,
      type: ExamType.midterm,
      dueAt: at(5, 8),
      topics: planSubjects[0].topics,
      reminders: const [
        ExamReminder.threeDaysBefore,
        ExamReminder.dayBefore,
        ExamReminder.morningOf,
      ],
      dailyNudge: true,
    ),
    PlannedProject(
      id: 'project-library-system',
      title: 'Library system',
      subjectId: ite13Subject,
      dueAt: at(8),
      members: const ['Ara', 'Jomar', 'Mika', ProjectTask.you],
      milestone: 'Milestone 2',
      tasks: const [
        ProjectTask(
          id: 'use-cases',
          title: 'Use cases',
          assignee: 'Mika',
          done: true,
        ),
        ProjectTask(
          id: 'wireframes',
          title: 'Wireframes',
          assignee: ProjectTask.you,
          done: true,
        ),
        ProjectTask(
          id: 'er-diagram',
          title: 'ER diagram',
          assignee: 'Ara',
          done: true,
        ),
        ProjectTask(
          id: 'login-screen',
          title: 'Login screen',
          assignee: ProjectTask.you,
        ),
        ProjectTask(
          id: 'database-setup',
          title: 'Database setup',
          assignee: 'Jomar',
        ),
      ],
    ),
    PlannedExam(
      id: ite13MidtermsId,
      title: 'ITE 13 Midterms',
      subjectId: ite13Subject,
      type: ExamType.midterm,
      dueAt: at(9, 8),
      topics: planSubjects[1].topics,
      reminders: const [ExamReminder.dayBefore, ExamReminder.morningOf],
      dailyNudge: true,
    ),
    PlannedExam(
      id: csc120LongQuizId,
      title: 'CSC 120 Long quiz',
      subjectId: csc120Subject,
      type: ExamType.longQuiz,
      dueAt: at(10, 10, 30),
      topics: planSubjects[3].topics,
      reminders: const [ExamReminder.dayBefore],
    ),
  ];
}

/// Today's study tasks. AP6 "Today · 18 min" lists the three still open;
/// with the two done ones they make Home's "3 activities remaining" (8).
List<PlanTask> todayPlanTasks(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return [
    PlanTask(
      id: 'today-warm-up',
      day: today,
      title: 'Warm-up: 10 cards',
      detail: 'Spaced repetition',
      minutes: 5,
      kind: PlanTaskKind.flashcards,
      targetId: 'hardware-flashcards',
      done: true,
    ),
    PlanTask(
      id: 'today-check-in',
      day: today,
      title: 'Number systems check-in',
      detail: '5 questions',
      minutes: 3,
      kind: PlanTaskKind.topic,
      done: true,
    ),
    PlanTask(
      id: 'today-due-cards',
      day: today,
      title: 'Review 12 due cards',
      detail: 'Spaced repetition',
      minutes: 8,
      kind: PlanTaskKind.flashcards,
      targetId: 'networking-flashcards',
    ),
    PlanTask(
      id: 'today-read',
      day: today,
      title: 'Week 3: Hardware',
      detail: 'Read and quick quiz',
      minutes: 6,
      kind: PlanTaskKind.read,
      targetId: 'week-3',
    ),
    PlanTask(
      id: 'today-boss',
      day: today,
      title: 'Boss rematch: The Hydra',
      detail: '5 due enumeration items',
      minutes: 4,
      kind: PlanTaskKind.boss,
    ),
  ];
}

/// What was done on a past [day] (AP6's strip marks it). // sample
List<PlanTask> pastPlanTasks(DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  final id = 'past-${date.year}-${date.month}-${date.day}';
  return switch (date.day % 3) {
    0 => [
      PlanTask(
        id: '$id-cards',
        day: date,
        title: 'Review 10 due cards',
        detail: 'Spaced repetition',
        minutes: 7,
        kind: PlanTaskKind.flashcards,
        targetId: 'networking-flashcards',
        done: true,
      ),
    ],
    1 => [
      PlanTask(
        id: '$id-read',
        day: date,
        title: 'Week 2: Number Systems',
        detail: 'Read and quick quiz',
        minutes: 6,
        kind: PlanTaskKind.read,
        targetId: 'week-2',
        done: true,
      ),
      PlanTask(
        id: '$id-mistakes',
        day: date,
        title: 'Fix 3 past mistakes',
        detail: 'Mistake bank',
        minutes: 4,
        kind: PlanTaskKind.mistakes,
        done: true,
      ),
    ],
    _ => [
      PlanTask(
        id: '$id-topic',
        day: date,
        title: 'Linked lists',
        detail: '10 cards + 5 questions',
        minutes: 12,
        kind: PlanTaskKind.topic,
        done: true,
      ),
    ],
  };
}

// ---------------------------------------------------------------------------
// Progress (AP9–AP11).

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// AP9 per range, for Data Structures. Semester: "Week 1 48%", "Now 76%",
/// "+28 points", "linked lists right 4 out of 5 times", seven weekly bars
/// rising like the design's. Month (the last four of those weeks) and week
/// (the last seven days, labelled by weekday) are // sample.
LearningProgress progressSample(ProgressRange range, DateTime now) {
  const highlight = ProgressHighlight(
    topic: 'linked lists',
    right: 4,
    outOf: 5,
  );
  const weekly = [0.48, 0.55, 0.52, 0.63, 0.67, 0.72, 0.76];
  switch (range) {
    case ProgressRange.semester:
      return LearningProgress(
        range: range,
        subjectId: dataStructuresSubject,
        subjectName: 'Data Structures',
        startLabel: 'Week 1',
        startScore: weekly.first,
        nowScore: weekly.last,
        trend: [
          for (var i = 0; i < weekly.length; i++)
            TrendPoint(label: 'W${i + 1}', score: weekly[i]),
        ],
        trendUnit: 'per week',
        highlight: highlight,
      );
    case ProgressRange.month:
      return LearningProgress(
        range: range,
        subjectId: dataStructuresSubject,
        subjectName: 'Data Structures',
        startLabel: 'Week 4',
        startScore: weekly[3],
        nowScore: weekly.last,
        trend: [
          for (var i = 3; i < weekly.length; i++)
            TrendPoint(label: 'W${i + 1}', score: weekly[i]),
        ],
        trendUnit: 'per week',
        highlight: highlight,
      );
    case ProgressRange.week:
      const daily = [0.72, 0.72, 0.73, 0.74, 0.74, 0.75, 0.76];
      final today = DateTime(now.year, now.month, now.day);
      return LearningProgress(
        range: range,
        subjectId: dataStructuresSubject,
        subjectName: 'Data Structures',
        startLabel:
            _weekdays[today.subtract(const Duration(days: 6)).weekday - 1],
        startScore: daily.first,
        nowScore: daily.last,
        trend: [
          for (var i = 0; i < daily.length; i++)
            TrendPoint(
              label:
                  _weekdays[DateTime(
                        today.year,
                        today.month,
                        today.day - 6 + i,
                      ).weekday -
                      1],
              score: daily[i],
            ),
        ],
        trendUnit: 'per day',
        highlight: highlight,
      );
  }
}

/// AP11 for the seven days up to [now]: "3h 40m", "186", "78%", "Linked
/// lists: 52% → 81%", "You fixed 9 mistakes", "12 classmates studied your
/// DS Week 6 Reviewer", "4 of them said it helped. 31 comments marked
/// helpful."
WeeklyRecap weeklyRecapSample(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  return WeeklyRecap(
    start: DateTime(today.year, today.month, today.day - 6),
    end: today,
    studyMinutes: 220,
    questions: 186,
    accuracy: 0.78,
    improvement: const RecapImprovement(
      topic: 'Linked lists',
      from: 0.52,
      to: 0.81,
      mistakesFixed: planMistakeCount,
    ),
    helped: const RecapHelped(
      classmates: 12,
      materialTitle: 'DS Week 6 Reviewer',
      saidHelped: 4,
      helpfulComments: 31,
    ),
  );
}
