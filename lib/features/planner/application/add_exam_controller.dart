import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../data/models/planner.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import 'planner_providers.dart';

/// The AP7 form: what is coming up, for which subject, when, on which
/// topics, and the reminders.
final class AddExamState {
  const AddExamState({
    required this.subjects,
    required this.subjectId,
    required this.date,
    this.type = ExamType.midterm,
    this.time = defaultTime,
    this.topics = const {},
    this.reminders = defaultReminders,
    this.dailyNudge = true,
    this.saving = false,
    this.failed = false,
  });

  /// AP7 draws 8:00 AM.
  static const defaultTime = (hour: 8, minute: 0);

  /// AP7 draws 3 days before, 1 day before and the morning of.
  static const defaultReminders = {
    ExamReminder.threeDaysBefore,
    ExamReminder.dayBefore,
    ExamReminder.morningOf,
  };

  final List<PlanSubject> subjects;
  final String? subjectId;
  final ExamType type;

  /// The exam's day (midnight) and time.
  final DateTime date;
  final ({int hour, int minute}) time;

  /// Chosen topics of the subject.
  final Set<String> topics;
  final Set<ExamReminder> reminders;
  final bool dailyNudge;
  final bool saving;

  /// The last save failed.
  final bool failed;

  PlanSubject? get subject {
    for (final subject in subjects) {
      if (subject.id == subjectId) return subject;
    }
    return null;
  }

  DateTime get startsAt =>
      DateTime(date.year, date.month, date.day, time.hour, time.minute);

  /// Whether the chosen day and time are still ahead of [now].
  bool isAhead(DateTime now) => startsAt.isAfter(now);

  bool canSave(DateTime now) =>
      subject != null && topics.isNotEmpty && isAhead(now) && !saving;

  /// What "Save and build my plan" sends: topics in syllabus order,
  /// reminders earliest first.
  ExamDraft get draft => ExamDraft(
    type: type,
    subjectId: subjectId!,
    startsAt: startsAt,
    topics: [
      for (final topic in subject?.topics ?? const <String>[])
        if (topics.contains(topic)) topic,
    ],
    reminders: [
      for (final reminder in ExamReminder.values)
        if (reminders.contains(reminder)) reminder,
    ],
    dailyNudge: dailyNudge,
  );

  AddExamState copyWith({
    List<PlanSubject>? subjects,
    String? subjectId,
    ExamType? type,
    DateTime? date,
    ({int hour, int minute})? time,
    Set<String>? topics,
    Set<ExamReminder>? reminders,
    bool? dailyNudge,
    bool? saving,
    bool? failed,
  }) => AddExamState(
    subjects: subjects ?? this.subjects,
    subjectId: subjectId ?? this.subjectId,
    type: type ?? this.type,
    date: date ?? this.date,
    time: time ?? this.time,
    topics: topics ?? this.topics,
    reminders: reminders ?? this.reminders,
    dailyNudge: dailyNudge ?? this.dailyNudge,
    saving: saving ?? this.saving,
    failed: failed ?? this.failed,
  );
}

/// AP7 "Add exam or quiz". Loads the subjects, starts as AP7 draws it (a
/// midterm for the first subject, a week ahead at 8:00 AM, every topic, three
/// reminders, the nudge on) and [save]s the exam, which builds its plan.
class AddExamController extends AsyncNotifier<AddExamState> {
  @override
  Future<AddExamState> build() async {
    final now = ref.watch(clockProvider)();
    final subjects = await ref
        .watch(studyPlanRepositoryProvider)
        .fetchSubjects();
    final first = subjects.isEmpty ? null : subjects.first;
    return AddExamState(
      subjects: subjects,
      subjectId: first?.id,
      date: DateTime(now.year, now.month, now.day + 7),
      topics: {...?first?.topics},
    );
  }

  void _update(AddExamState Function(AddExamState form) change) {
    final form = state.value;
    if (form == null || form.saving) return;
    state = AsyncData(change(form).copyWith(failed: false));
  }

  void setType(ExamType type) => _update((f) => f.copyWith(type: type));

  /// Picks a subject; every one of its topics starts chosen.
  void setSubject(String subjectId) => _update((f) {
    if (f.subjectId == subjectId) return f;
    final next = f.copyWith(subjectId: subjectId);
    return next.copyWith(topics: {...?next.subject?.topics});
  });

  void setDate(DateTime date) => _update(
    (f) => f.copyWith(date: DateTime(date.year, date.month, date.day)),
  );

  void setTime(int hour, int minute) =>
      _update((f) => f.copyWith(time: (hour: hour, minute: minute)));

  void toggleTopic(String topic) => _update(
    (f) => f.copyWith(
      topics: f.topics.contains(topic)
          ? ({...f.topics}..remove(topic))
          : {...f.topics, topic},
    ),
  );

  void toggleReminder(ExamReminder reminder) => _update(
    (f) => f.copyWith(
      reminders: f.reminders.contains(reminder)
          ? ({...f.reminders}..remove(reminder))
          : {...f.reminders, reminder},
    ),
  );

  void setDailyNudge(bool on) => _update((f) => f.copyWith(dailyNudge: on));

  void dismissFailure() {
    final form = state.value;
    if (form != null && form.failed) {
      state = AsyncData(form.copyWith(failed: false));
    }
  }

  /// Saves the exam and refreshes the planner. Returns the saved exam, or
  /// null when the form is not ready or the save failed ([AddExamState.failed]).
  Future<PlannedExam?> save() async {
    final form = state.value;
    if (form == null || !form.canSave(ref.read(clockProvider)())) return null;
    final keepAlive = ref.keepAlive();
    state = AsyncData(form.copyWith(saving: true, failed: false));
    try {
      final exam = await ref
          .read(studyPlanRepositoryProvider)
          .addExam(form.draft);
      if (!ref.mounted) return exam;
      ref
        ..invalidate(plannerItemsProvider)
        ..invalidate(plannerWeekProvider);
      state = AsyncData(form.copyWith(saving: false));
      return exam;
    } on RepositoryException {
      if (ref.mounted) {
        state = AsyncData(form.copyWith(saving: false, failed: true));
      }
      return null;
    } finally {
      keepAlive.close();
    }
  }
}

final addExamControllerProvider =
    AsyncNotifierProvider.autoDispose<AddExamController, AddExamState>(
      AddExamController.new,
    );
