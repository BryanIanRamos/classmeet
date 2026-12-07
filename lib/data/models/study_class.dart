/// A class the user joined (93, 85, 13.1), or one a code finds (CF1).
final class StudyClass {
  const StudyClass({
    required this.id,
    required this.code,
    required this.title,
    required this.teacher,
    this.newUpdates = 0,
    this.reviewerCount = 0,
    this.quizCount = 0,
    this.setCount = 0,
    this.plannerCount = 0,
    this.section,
    this.school,
    this.term,
    this.studentCount,
  });

  final String id;

  /// e.g. "ITE13".
  final String code;
  final String title;

  /// e.g. "Prof. Rhea Santos".
  final String teacher;

  /// "1 new update" (93); 0 shows "You're all caught up".
  final int newUpdates;
  final int reviewerCount;
  final int quizCount;
  final int setCount;
  final int plannerCount;

  /// "BSIT 2A" (CF2's "Prof. Rhea Santos · BSIT 2A").
  final String? section;

  /// "Caraga State University" (CF1).
  final String? school;

  /// "1st semester 2026–27" (CF1).
  final String? term;

  /// "38 students" (CF1).
  final int? studentCount;

  bool get hasNewUpdates => newUpdates > 0;

  StudyClass copyWith({
    String? id,
    String? code,
    String? title,
    String? teacher,
    int? newUpdates,
    int? reviewerCount,
    int? quizCount,
    int? setCount,
    int? plannerCount,
    String? section,
    String? school,
    String? term,
    int? studentCount,
  }) {
    return StudyClass(
      id: id ?? this.id,
      code: code ?? this.code,
      title: title ?? this.title,
      teacher: teacher ?? this.teacher,
      newUpdates: newUpdates ?? this.newUpdates,
      reviewerCount: reviewerCount ?? this.reviewerCount,
      quizCount: quizCount ?? this.quizCount,
      setCount: setCount ?? this.setCount,
      plannerCount: plannerCount ?? this.plannerCount,
      section: section ?? this.section,
      school: school ?? this.school,
      term: term ?? this.term,
      studentCount: studentCount ?? this.studentCount,
    );
  }
}
