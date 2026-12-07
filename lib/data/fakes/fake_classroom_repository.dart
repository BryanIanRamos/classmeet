import '../models/classroom.dart';
import '../models/study_class.dart';
import '../repositories/classroom_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/class_samples.dart';
import 'samples/classroom_samples.dart';

/// In-memory [ClassroomRepository]. ITE13 has the designs' stream,
/// materials, quizzes and people; the other sample classes a welcome post
/// and their teacher (GAP-58). The empty scenario has no posts, materials,
/// quizzes or classmates. Times come from [clock] when the fake is made.
class FakeClassroomRepository implements ClassroomRepository {
  FakeClassroomRepository(this._config, {DateTime Function()? clock})
    : _now = (clock ?? DateTime.now)();

  final FakeConfig _config;
  final DateTime _now;

  /// Friend requests sent here, by member id.
  final _requested = <String>{};

  StudyClass _class(String classId) {
    for (final c in [...sampleClasses, joinableClass]) {
      if (c.id == classId) return c;
    }
    throw RepositoryException('Unknown class: $classId');
  }

  @override
  Future<List<ClassPost>> fetchPosts(String classId) =>
      _config.answerList('fetchPosts', () {
        final studyClass = _class(classId);
        return classId == ite13
            ? ite13Posts(_now)
            : welcomePosts(studyClass, _now);
      });

  @override
  Future<List<ClassMaterial>> fetchMaterials(String classId) =>
      _config.answerList('fetchMaterials', () {
        _class(classId);
        return classId == ite13 ? List.of(ite13Materials) : [];
      });

  @override
  Future<List<ClassQuiz>> fetchQuizzes(String classId) =>
      _config.answerList('fetchQuizzes', () {
        _class(classId);
        return classId == ite13 ? ite13Quizzes(_now) : [];
      });

  @override
  Future<ClassQuiz> fetchQuiz(String classId, String classQuizId) =>
      _config.answer('fetchQuiz', () {
        _class(classId);
        final quizzes = classId == ite13 ? ite13Quizzes(_now) : <ClassQuiz>[];
        for (final quiz in quizzes) {
          if (quiz.id == classQuizId) return quiz;
        }
        throw RepositoryException('Unknown class quiz: $classQuizId');
      });

  @override
  Future<ClassRoster> fetchRoster(String classId) => _config.answer(
    'fetchRoster',
    () => _roster(classId),
    empty: () {
      final roster = _roster(classId);
      return ClassRoster(
        teacher: roster.teacher,
        classmates: const [],
        classmateCount: 0,
      );
    },
  );

  @override
  Future<ClassMember> requestFriend(String classId, String memberId) =>
      _config.answer('requestFriend', () {
        final member = _roster(classId).classmates.firstWhere(
          (m) => m.id == memberId,
          orElse: () => throw RepositoryException('Unknown member: $memberId'),
        );
        if (member.friendship == Friendship.none) _requested.add(memberId);
        return _withRequests(member);
      });

  ClassRoster _roster(String classId) {
    final studyClass = _class(classId);
    final roster = classId == ite13
        ? ite13Roster
        : teacherOnlyRoster(studyClass);
    return ClassRoster(
      teacher: roster.teacher,
      classmates: [for (final m in roster.classmates) _withRequests(m)],
      classmateCount: roster.classmateCount,
    );
  }

  ClassMember _withRequests(ClassMember member) =>
      _requested.contains(member.id)
      ? member.copyWith(friendship: Friendship.requested)
      : member;
}
