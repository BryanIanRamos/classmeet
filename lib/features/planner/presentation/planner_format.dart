import '../../../core/format/dates.dart';
import '../../../core/router/routes.dart';
import '../../../data/models/planner.dart';

/// Where a planned task leads. A session of an exam's plan opens that plan
/// (AP8); the others open the tool they name: a deck ("Review 12 due
/// cards", AP6 → CS6 in the prototype), a reviewer ("Week 3: Hardware"),
/// the mistake bank, the quizzes. A boss rematch opens Play (no boss fight
/// is designed, GAP-64).
String routeOfTask(PlanTask task) {
  if (task.examId case final examId?) return Routes.examPlan(examId);
  return switch (task.kind) {
    PlanTaskKind.flashcards => switch (task.targetId) {
      final deckId? => Routes.flashcards(deckId),
      null => Routes.studyTool('flashcards'),
    },
    PlanTaskKind.read => switch (task.targetId) {
      final materialId? => Routes.reader(materialId),
      null => Routes.study,
    },
    PlanTaskKind.boss => Routes.play,
    PlanTaskKind.mistakes => Routes.mistakeBank,
    PlanTaskKind.topic || PlanTaskKind.mockExam => Routes.studyQuizzes,
  };
}

/// Whether [route] is a tab root, which the app goes to rather than pushes.
bool isTabRoute(String route) =>
    route == Routes.play || route == Routes.study || route == Routes.home;

/// "Spaced repetition · 8 min" (AP6), or "Done · Spaced repetition · 7 min".
String taskSubtitleOf(PlanTask task) =>
    [if (task.done) 'Done', task.detail, '${task.minutes} min'].join(' · ');

/// The day list's heading: "Today · 18 min" (AP6), "Fri, Dec 11 · 20 min",
/// or the day alone when nothing is left.
String dayHeadingOf(PlanDay day, DateTime now) {
  final name = sameDay(day.date, now) ? 'Today' : weekdayMonthDay(day.date);
  final minutes = day.minutesLeft;
  return minutes > 0 ? '$name · $minutes min' : name;
}
