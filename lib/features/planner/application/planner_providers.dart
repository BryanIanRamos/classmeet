import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/planner.dart';
import '../../../data/providers.dart';

/// The planner's exams, task deadlines and projects, soonest first, exams
/// with their readiness (AP6, AP12).
final plannerItemsProvider = FutureProvider.autoDispose<List<PlannerItem>>(
  (ref) => ref.watch(studyPlanRepositoryProvider).fetchPlannerItems(),
);

/// Monday to Sunday of the week whose Monday is the argument, each day with
/// its study tasks (AP6). Pass [mondayOf] a day.
final plannerWeekProvider = FutureProvider.autoDispose
    .family<List<PlanDay>, DateTime>(
      (ref, monday) => ref.watch(studyPlanRepositoryProvider).fetchWeek(monday),
    );

/// The subjects to plan for, with their topics (AP7).
final planSubjectsProvider = FutureProvider.autoDispose<List<PlanSubject>>(
  (ref) => ref.watch(studyPlanRepositoryProvider).fetchSubjects(),
);

/// One exam's plan with its subject, for "your Data Structures midterm"
/// (AP8).
final examPlanProvider = FutureProvider.autoDispose
    .family<({ExamPlan plan, PlanSubject? subject}), String>((
      ref,
      examId,
    ) async {
      final repo = ref.watch(studyPlanRepositoryProvider);
      final plan = await repo.fetchExamPlan(examId);
      final subjects = await repo.fetchSubjects();
      PlanSubject? subject;
      for (final s in subjects) {
        if (s.id == plan.exam.subjectId) subject = s;
      }
      return (plan: plan, subject: subject);
    });

/// Midnight of the Monday of the week holding [day].
DateTime mondayOf(DateTime day) =>
    DateTime(day.year, day.month, day.day - day.weekday + 1);

/// The exam AP6's card follows: the soonest midterm, finals or board exam
/// still ahead of [now], else the soonest exam (INC-87). [items] come
/// soonest first.
PlannedExam? focusExamOf(List<PlannerItem> items, DateTime now) {
  final ahead = [
    for (final item in items)
      if (item is PlannedExam && item.dueAt.isAfter(now)) item,
  ];
  for (final exam in ahead) {
    if (exam.type.isMajor) return exam;
  }
  return ahead.isEmpty ? null : ahead.first;
}

/// AP6 "Upcoming": the exams still ahead of [now] other than [focus],
/// soonest first.
List<PlannedExam> upcomingExamsOf(
  List<PlannerItem> items,
  PlannedExam? focus,
  DateTime now,
) => [
  for (final item in items)
    if (item is PlannedExam && item.dueAt.isAfter(now) && item.id != focus?.id)
      item,
];
