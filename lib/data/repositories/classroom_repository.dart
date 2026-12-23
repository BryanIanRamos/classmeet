import '../models/classroom.dart';

/// What is inside a class the student joined (v2 CF2–CF6): the teacher's
/// stream, the class materials and quizzes, and the people. Every call
/// throws a `RepositoryException` for an unknown class.
abstract interface class ClassroomRepository {
  /// The stream (CF2), newest first.
  Future<List<ClassPost>> fetchPosts(String classId);

  /// The class materials (CF3), newest week first, in the teacher's order
  /// within a week.
  Future<List<ClassMaterial>> fetchMaterials(String classId);

  /// The class quizzes (CF4): what is to do first (soonest due first), then
  /// what is done, then what was missed.
  Future<List<ClassQuiz>> fetchQuizzes(String classId);

  /// One class quiz (CF5). Throws for an unknown quiz.
  Future<ClassQuiz> fetchQuiz(String classId, String classQuizId);

  /// The teacher and the classmates (CF6).
  Future<ClassRoster> fetchRoster(String classId);

  /// Asks the classmate [memberId] to be friends ("Add friend" →
  /// "Requested", CF6) and returns them as they are now. Asking again, or
  /// asking a friend, changes nothing.
  Future<ClassMember> requestFriend(String classId, String memberId);
}
