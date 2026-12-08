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
