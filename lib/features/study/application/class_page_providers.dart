import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/format/dates.dart';
import '../../../data/models/classroom.dart';
import '../../../data/models/study_class.dart';
import '../../../data/providers.dart';

/// The tabs of a class page (CF2–CF6), named as in its `?tab=` value.
enum ClassTab {
  stream('Stream'),
  materials('Materials'),
  quizzes('Quizzes'),
  people('People');

  const ClassTab(this.label);

  final String label;

  /// The tab a `?tab=` value names; anything else is the stream.
  static ClassTab of(String? name) =>
      values.firstWhere((t) => t.name == name, orElse: () => ClassTab.stream);
}

/// What the Stream tab (CF2) shows: the teacher's posts, newest first, the
/// class materials they attach (by id), and the quiz due tonight, if any.
typedef ClassStream = ({
  List<ClassPost> posts,
  Map<String, ClassMaterial> attachments,
  ClassQuiz? dueTonight,
});

/// The Stream tab of the class [classId]. Fails for an unknown class.
final classStreamProvider = FutureProvider.autoDispose
    .family<ClassStream, String>((ref, classId) async {
      final classroom = ref.watch(classroomRepositoryProvider);
      final now = ref.watch(clockProvider)();
      final (posts, materials, quizzes) = await (
        classroom.fetchPosts(classId),
        classroom.fetchMaterials(classId),
        classroom.fetchQuizzes(classId),
      ).wait;
      final attached = {for (final p in posts) ?p.materialId};
      return (
        posts: posts,
        attachments: {
          for (final m in materials)
            if (attached.contains(m.id)) m.id: m,
        },
        dueTonight: dueTonightOf(quizzes, now),
      );
    });

/// The first quiz still to do that is due later today ("Due tonight").
ClassQuiz? dueTonightOf(List<ClassQuiz> quizzes, DateTime now) {
  for (final quiz in quizzes) {
    final due = quiz.dueAt;
    if (quiz.status == ClassQuizStatus.toDo &&
        due != null &&
        sameDay(due, now) &&
        !due.isBefore(now)) {
      return quiz;
    }
  }
  return null;
}

/// What an assigned quiz's page (CF5) shows: the quiz and its class.
typedef ClassQuizView = ({StudyClass studyClass, ClassQuiz quiz});

/// One quiz of a class, with the class: `(classId, classQuizId)`.
final classQuizProvider = FutureProvider.autoDispose
    .family<ClassQuizView, (String, String)>((ref, ids) async {
      final (classId, quizId) = ids;
      final (studyClass, quiz) = await (
        ref.watch(classRepositoryProvider).fetchClass(classId),
        ref.watch(classroomRepositoryProvider).fetchQuiz(classId, quizId),
      ).wait;
      return (studyClass: studyClass, quiz: quiz);
    });

/// The Materials tab of the class [classId] (CF3): newest week first.
final classMaterialsProvider = FutureProvider.autoDispose
    .family<List<ClassMaterial>, String>(
      (ref, classId) =>
          ref.watch(classroomRepositoryProvider).fetchMaterials(classId),
    );

/// The Quizzes tab of the class [classId] (CF4): to do soonest first, then
/// done, then missed.
final classQuizzesProvider = FutureProvider.autoDispose
    .family<List<ClassQuiz>, String>(
      (ref, classId) =>
          ref.watch(classroomRepositoryProvider).fetchQuizzes(classId),
    );

/// One week of a class's materials (CF3): "Week 6 · Normalization".
typedef ClassWeek = ({int week, String topic, List<ClassMaterial> materials});

/// [materials] in weeks, in their order, keeping those whose title or week
/// topic contains [query] (any case; blank keeps all). Weeks left empty
/// are dropped.
List<ClassWeek> classWeeksOf(
  List<ClassMaterial> materials, {
  String query = '',
}) {
  final needle = query.trim().toLowerCase();
  final weeks = <ClassWeek>[];
  for (final m in materials) {
    if (needle.isNotEmpty &&
        !m.title.toLowerCase().contains(needle) &&
        !m.weekTopic.toLowerCase().contains(needle)) {
      continue;
    }
    if (weeks.isEmpty || weeks.last.week != m.week) {
      weeks.add((week: m.week, topic: m.weekTopic, materials: [m]));
    } else {
      weeks.last.materials.add(m);
    }
  }
  return weeks;
}

/// "Download Weeks 5–6 for offline", "Download Week 6 for offline": the
/// weeks [materials] span (CF3). Null without materials.
String? downloadLabelOf(List<ClassMaterial> materials) {
  if (materials.isEmpty) return null;
  final weeks = [for (final m in materials) m.week]..sort();
  final (first, last) = (weeks.first, weeks.last);
  final span = first == last ? 'Week $first' : 'Weeks $first–$last';
  return 'Download $span for offline';
}

/// The quizzes of [status], or all of them when null (CF4's chips).
List<ClassQuiz> classQuizzesOf(
  List<ClassQuiz> quizzes,
  ClassQuizStatus? status,
) => status == null
    ? quizzes
    : [
        for (final q in quizzes)
          if (q.status == status) q,
      ];
