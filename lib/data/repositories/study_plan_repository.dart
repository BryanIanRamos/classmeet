import '../models/learning_progress.dart';
import '../models/planner.dart';
import '../models/study_plan.dart';

/// The student's study plan: Home's hero card and "Coming up next" (8), the
/// planner (AP6–AP8, AP12) and progress (AP9–AP11).
abstract interface class StudyPlanRepository {
  /// Today's planned activities, done and total (8).
  Future<DailyProgress> fetchDailyProgress();

  /// Home's upcoming deadlines, soonest first (8).
  Future<List<PlanGoal>> fetchUpcoming();

  // Planner -----------------------------------------------------------------

  /// The subjects the student can plan for, with their topics (AP7).
  Future<List<PlanSubject>> fetchSubjects();

  /// Exams, task deadlines and group projects, soonest first; done tasks
  /// included (AP6 "Upcoming", AP12). Exams carry their readiness.
  Future<List<PlannerItem>> fetchPlannerItems();

  /// The seven days, Monday to Sunday, of the week holding [day], each with
  /// its study tasks: what was done before today, today's list, and the
  /// exam plans' sessions after it (AP6).
  Future<List<PlanDay>> fetchWeek(DateTime day);

  /// One exam with its readiness and daily sessions (AP8).
  Future<ExamPlan> fetchExamPlan(String examId);

  /// Saves an exam or quiz and builds its plan ("Save and build my plan",
  /// AP7). Returns the exam with its readiness.
  Future<PlannedExam> addExam(ExamDraft draft);

  /// Ticks a task deadline off, or back on (AP12).
  Future<PlannedTask> setTaskDone(String taskId, {required bool done});

  /// Ticks a group-project task off, or back on (AP12).
  Future<PlannedProject> setProjectTaskDone(
    String projectId,
    String taskId, {
    required bool done,
  });

  // Progress ----------------------------------------------------------------

  /// Progress over [range]: before vs now and the mastery trend (AP9).
  Future<LearningProgress> fetchProgress(ProgressRange range);

  /// A subject's topics and how well each is known (AP9 "Topics", AP10).
  Future<SubjectMastery> fetchMastery(String subjectId);

  /// The last seven days (AP11).
  Future<WeeklyRecap> fetchWeeklyRecap();
}
