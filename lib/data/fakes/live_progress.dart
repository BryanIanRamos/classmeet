import '../models/attempt.dart';
import '../models/learning_progress.dart';
import '../models/planner.dart';
import 'fake_study_log.dart';

/// Live progress (D-46): the planner fake's sample history moved by what the
/// student answers while the app runs ([FakeStudyLog]). Each sample score
/// counts as [priorWeight] answers, so one quiz moves it a little and a few
/// quizzes move it a lot; without a sample (a new student) the answers are
/// the whole score.
const priorWeight = 5;

String _norm(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

/// The planner subject of class [classCode] ("ITE13" → ITE 13), or null.
PlanSubject? subjectOfClass(String classCode, List<PlanSubject> subjects) {
  final code = _norm(classCode);
  for (final s in subjects) {
    if (_norm(s.classId ?? '') == code || _norm(s.name) == code) return s;
  }
  return null;
}

/// Words in a quiz title that name a topic without saying it.
const _aliases = {
  'computing': 'Computer basics',
  'binary': 'Number systems',
  'networking': 'Networks',
};

/// The topic of [subject] that [answer] practised: the one its quiz title or
/// question topic names ("Week 2: Number Systems Quiz" → Number systems),
/// or null for a quiz across topics.
String? topicOf(LoggedAnswer answer, PlanSubject subject) {
  final text = '${answer.quizTitle} ${answer.topic ?? ''}'.toLowerCase();
  for (final topic in subject.topics) {
    final name = topic.toLowerCase();
    final stem = name.endsWith('s') ? name.substring(0, name.length - 1) : name;
    if (text.contains(stem)) return topic;
  }
  for (final MapEntry(:key, :value) in _aliases.entries) {
    if (text.contains(key) && subject.topics.contains(value)) return value;
  }
  return null;
}

/// [base] moved by [right] of [total] answers.
double blend(double base, int right, int total, {required bool hasBase}) {
  if (total == 0) return base;
  if (!hasBase) return right / total;
  return (base * priorWeight + right) / (priorWeight + total);
}

/// The answers given in [subject]'s class.
Iterable<LoggedAnswer> answersOf(
  PlanSubject subject,
  Iterable<LoggedAnswer> answers,
  List<PlanSubject> subjects,
) => answers.where(
  (a) => subjectOfClass(a.classCode, subjects)?.id == subject.id,
);

/// [base] with each topic moved by the answers that practised it.
SubjectMastery liveMastery(
  SubjectMastery base,
  PlanSubject subject,
  Iterable<LoggedAnswer> answers, {
  required bool hasBase,
}) {
  final byTopic = <String, ({int right, int total})>{};
  for (final a in answers) {
    final topic = topicOf(a, subject);
    if (topic == null) continue;
    final was = byTopic[topic] ?? (right: 0, total: 0);
    byTopic[topic] = (
      right: was.right + (a.correct ? 1 : 0),
      total: was.total + 1,
    );
  }
  if (byTopic.isEmpty) return base;
  return base.copyWith(
    topics: [
      for (final t in base.topics)
        switch (byTopic[t.name]) {
          null => t,
          final n => t.copyWith(
            score: blend(t.score, n.right, n.total, hasBase: hasBase),
          ),
        },
    ],
  );
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// The buckets of [range] up to [now], oldest first: seven weeks (W1–W7)
/// for the semester, the last four (W4–W7) for the month, seven days for
/// the week; each with its label and start.
List<({String label, DateTime start})> _buckets(
  ProgressRange range,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final monday = DateTime(
    today.year,
    today.month,
    today.day - today.weekday + 1,
  );
  DateTime week(int i) =>
      DateTime(monday.year, monday.month, monday.day - 7 * (6 - i));
  return switch (range) {
    ProgressRange.semester => [
      for (var i = 0; i < 7; i++) (label: 'W${i + 1}', start: week(i)),
    ],
    ProgressRange.month => [
      for (var i = 3; i < 7; i++) (label: 'W${i + 1}', start: week(i)),
    ],
    ProgressRange.week => [
      for (var i = 0; i < 7; i++)
        (
          label:
              _weekdays[DateTime(
                    today.year,
                    today.month,
                    today.day - 6 + i,
                  ).weekday -
                  1],
          start: DateTime(today.year, today.month, today.day - 6 + i),
        ),
    ],
  };
}

/// [base] (the sample, or an empty range) for the subject the student
/// answered most in [range]: its score before the range, then after each
/// week or day. With no answers in the range, [base] as it is.
LearningProgress liveProgress(
  LearningProgress base,
  List<LoggedAnswer> answers,
  List<PlanSubject> subjects, {
  required DateTime now,
  required double Function(PlanSubject subject) startOf,
}) {
  final buckets = _buckets(base.range, now);
  final from = buckets.first.start;
  final inRange = answers.where((a) => !a.at.isBefore(from)).toList();
  final counts = <String, int>{};
  for (final a in inRange) {
    final s = subjectOfClass(a.classCode, subjects);
    if (s != null) counts[s.id] = (counts[s.id] ?? 0) + 1;
  }
  if (counts.isEmpty) return base;
  final top = counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  final subject = subjects.firstWhere((s) => s.id == top);
  final mine = answersOf(subject, answers, subjects).toList();
  final hasBase = base.subjectId != null;

  var score = startOf(subject);
  var seen = hasBase;
  void take(Iterable<LoggedAnswer> group) {
    final list = group.toList();
    if (list.isEmpty) return;
    final right = list.where((a) => a.correct).length;
    score = blend(score, right, list.length, hasBase: seen);
    seen = true;
  }

  take(mine.where((a) => a.at.isBefore(from)));
  final trend = <TrendPoint>[];
  for (var i = 0; i < buckets.length; i++) {
    final start = buckets[i].start;
    final end = i + 1 < buckets.length ? buckets[i + 1].start : null;
    take(
      mine.where(
        (a) => !a.at.isBefore(start) && (end == null || a.at.isBefore(end)),
      ),
    );
    trend.add(TrendPoint(label: buckets[i].label, score: score));
  }

  ProgressHighlight? highlight;
  final byTopic = <String, ({int right, int total})>{};
  for (final a in mine.where((a) => !a.at.isBefore(from))) {
    final topic = topicOf(a, subject);
    if (topic == null) continue;
    final was = byTopic[topic] ?? (right: 0, total: 0);
    byTopic[topic] = (
      right: was.right + (a.correct ? 1 : 0),
      total: was.total + 1,
    );
  }
  for (final MapEntry(key: topic, value: n) in byTopic.entries) {
    if (n.total < 3 || n.right == 0) continue;
    final h = highlight;
    if (h == null ||
        n.right / n.total > h.right / h.outOf ||
        (n.right / n.total == h.right / h.outOf && n.total > h.outOf)) {
      highlight = ProgressHighlight(
        topic: topic.toLowerCase(),
        right: n.right,
        outOf: n.total,
      );
    }
  }

  return LearningProgress(
    range: base.range,
    subjectId: subject.id,
    subjectName: subject.name,
    startLabel: switch (base.range) {
      ProgressRange.semester => 'Week 1',
      ProgressRange.month => 'Week 4',
      ProgressRange.week => buckets.first.label,
    },
    startScore: trend.first.score,
    nowScore: trend.last.score,
    trend: trend,
    trendUnit: base.range == ProgressRange.week ? 'per day' : 'per week',
    highlight:
        highlight ?? (base.subjectId == subject.id ? base.highlight : null),
  );
}

/// [base] with the last seven days' answers and finished quizzes added:
/// more questions, the accuracy over all of them, and the quizzes' time.
WeeklyRecap liveRecap(
  WeeklyRecap base,
  List<LoggedAnswer> answers,
  List<Attempt> finished,
) {
  final from = base.start;
  final week = answers.where((a) => !a.at.isBefore(from)).toList();
  if (week.isEmpty) return base;
  final right = week.where((a) => a.correct).length;
  final questions = base.questions + week.length;
  var seconds = 0;
  for (final a in finished) {
    final end = a.finishedAt;
    if (end == null || end.isBefore(from)) continue;
    seconds += end.difference(a.startedAt).inSeconds;
  }
  return base.copyWith(
    questions: questions,
    accuracy: (base.questions * base.accuracy + right) / questions,
    studyMinutes: base.studyMinutes + (seconds / 60).ceil(),
  );
}
