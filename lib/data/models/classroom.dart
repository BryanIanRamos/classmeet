/// What is inside a class (v2 Classes and friends, CF2–CF6): the teacher's
/// stream, the class materials and quizzes, and the people.
library;

/// A teacher's post on the class stream (CF2): "Midterm covers Weeks 1–6…".
final class ClassPost {
  const ClassPost({
    required this.id,
    required this.classId,
    required this.author,
    required this.postedAt,
    required this.text,
    this.materialId,
    this.reviewQuizId,
  });

  final String id;
  final String classId;

  /// "Prof. Santos".
  final String author;
  final DateTime postedAt;
  final String text;

  /// A class material attached to the post ("Reviewer: 1NF to 3NF"), by
  /// [ClassMaterial.id].
  final String? materialId;

  /// A class quiz whose answers the post points to ("Review missed items"),
  /// by [ClassQuiz.id].
  final String? reviewQuizId;

  ClassPost copyWith({
    String? id,
    String? classId,
    String? author,
    DateTime? postedAt,
    String? text,
    String? materialId,
    String? reviewQuizId,
  }) => ClassPost(
    id: id ?? this.id,
    classId: classId ?? this.classId,
    author: author ?? this.author,
    postedAt: postedAt ?? this.postedAt,
    text: text ?? this.text,
    materialId: materialId ?? this.materialId,
    reviewQuizId: reviewQuizId ?? this.reviewQuizId,
  );
}

/// What a class material is (CF3).
enum ClassMaterialKind {
  /// "Lecture slides: Normalization", "PDF · 24 pages".
  slides,

  /// "Reviewer: 1NF to 3NF", "Teacher reviewer · 12 min read", with Read,
  /// AI Explain and Flashcards.
  reviewer,

  /// "Practice set: Cardinality", "10 items · Best score 80%".
  practiceSet,
}

/// One material the teacher shares in a class (CF3), under its week
/// ("Week 6 · Normalization").
final class ClassMaterial {
  const ClassMaterial({
    required this.id,
    required this.classId,
    required this.week,
    required this.weekTopic,
    required this.title,
    required this.kind,
    this.pages,
    this.readMinutes,
    this.itemCount,
    this.bestPercent,
    this.isNew = false,
    this.isRead = false,
    this.studyMaterialId,
    this.quizId,
  });

  final String id;
  final String classId;
  final int week;

  /// "Normalization": the week's heading after "Week 6 · ".
  final String weekTopic;
  final String title;
  final ClassMaterialKind kind;

  /// Slides: "PDF · 24 pages".
  final int? pages;

  /// A reviewer: "12 min read".
  final int? readMinutes;

  /// A practice set: "10 items".
  final int? itemCount;

  /// A practice set already tried: "Best score 80%".
  final int? bestPercent;

  /// "New" (shared since the student last looked).
  final bool isNew;

  /// "· Read" after the slides' line.
  final bool isRead;

  /// The reader material it opens, if any.
  final String? studyMaterialId;

  /// The quiz a practice set plays.
  final String? quizId;

  ClassMaterial copyWith({
    String? id,
    String? classId,
    int? week,
    String? weekTopic,
    String? title,
    ClassMaterialKind? kind,
    int? pages,
    int? readMinutes,
    int? itemCount,
    int? bestPercent,
    bool? isNew,
    bool? isRead,
    String? studyMaterialId,
    String? quizId,
  }) => ClassMaterial(
    id: id ?? this.id,
    classId: classId ?? this.classId,
    week: week ?? this.week,
    weekTopic: weekTopic ?? this.weekTopic,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    pages: pages ?? this.pages,
    readMinutes: readMinutes ?? this.readMinutes,
    itemCount: itemCount ?? this.itemCount,
    bestPercent: bestPercent ?? this.bestPercent,
    isNew: isNew ?? this.isNew,
    isRead: isRead ?? this.isRead,
    studyMaterialId: studyMaterialId ?? this.studyMaterialId,
    quizId: quizId ?? this.quizId,
  );
}

/// How a class quiz counts (CF4, CF5).
enum ClassQuizMode {
  practice('Practice'),
  graded('Graded');

  const ClassQuizMode(this.label);
  final String label;
}

/// Where the student stands with a class quiz (CF4's filter chips).
enum ClassQuizStatus {
  toDo('To do'),
  done('Done'),
  missed('Missed');

  const ClassQuizStatus(this.label);
  final String label;
}

/// A quiz the teacher sets in a class (CF4, CF5).
final class ClassQuiz {
  const ClassQuiz({
    required this.id,
    required this.classId,
    required this.title,
    required this.mode,
    required this.status,
    this.quizId,
    this.itemCount,
    this.timeLimit,
    this.attempts,
    this.dueAt,
    this.closedAt,
    this.score,
    this.bestPercent,
    this.answersUnlocked = false,
  });

  final String id;
  final String classId;

  /// "Quiz 4: Normalization".
  final String title;
  final ClassQuizMode mode;
  final ClassQuizStatus status;

  /// The quiz it plays, if it can be played.
  final String? quizId;

  /// "20 items".
  final int? itemCount;

  /// "30 min".
  final Duration? timeLimit;

  /// Attempts allowed; null is "Unlimited attempts".
  final int? attempts;

  /// "Due Fri, Oct 10, 11:59 PM".
  final DateTime? dueAt;

  /// A missed quiz: "Closed Oct 2".
  final DateTime? closedAt;

  /// A graded quiz done: "18/20".
  final int? score;

  /// A practice quiz done: "Best 80%".
  final int? bestPercent;

  /// "Answers and comments unlocked" (after the due date).
  final bool answersUnlocked;

  ClassQuiz copyWith({
    String? id,
    String? classId,
    String? title,
    ClassQuizMode? mode,
    ClassQuizStatus? status,
    String? quizId,
    int? itemCount,
    Duration? timeLimit,
    int? attempts,
    DateTime? dueAt,
    DateTime? closedAt,
    int? score,
    int? bestPercent,
    bool? answersUnlocked,
  }) => ClassQuiz(
    id: id ?? this.id,
    classId: classId ?? this.classId,
    title: title ?? this.title,
    mode: mode ?? this.mode,
    status: status ?? this.status,
    quizId: quizId ?? this.quizId,
    itemCount: itemCount ?? this.itemCount,
    timeLimit: timeLimit ?? this.timeLimit,
    attempts: attempts ?? this.attempts,
    dueAt: dueAt ?? this.dueAt,
    closedAt: closedAt ?? this.closedAt,
    score: score ?? this.score,
    bestPercent: bestPercent ?? this.bestPercent,
    answersUnlocked: answersUnlocked ?? this.answersUnlocked,
  );
}

/// Whether a classmate is a friend (CF6): "Friends", "Add friend" or
/// "Requested".
enum Friendship { none, requested, friends }

/// A person in a class (CF6): the teacher or a classmate.
final class ClassMember {
  const ClassMember({
    required this.id,
    required this.name,
    required this.caption,
    this.isTeacher = false,
    this.friendship = Friendship.none,
  });

  final String id;

  /// "Ara Dela Cruz".
  final String name;

  /// "BSIT 2A" for a classmate, "Teacher · CSU" for the teacher.
  final String caption;
  final bool isTeacher;
  final Friendship friendship;

  ClassMember copyWith({
    String? id,
    String? name,
    String? caption,
    bool? isTeacher,
    Friendship? friendship,
  }) => ClassMember(
    id: id ?? this.id,
    name: name ?? this.name,
    caption: caption ?? this.caption,
    isTeacher: isTeacher ?? this.isTeacher,
    friendship: friendship ?? this.friendship,
  );
}

/// The people of a class (CF6): its teacher, the classmates listed, and how
/// many classmates there are ("Classmates (38)").
final class ClassRoster {
  const ClassRoster({
    required this.teacher,
    required this.classmates,
    required this.classmateCount,
  });

  final ClassMember teacher;
  final List<ClassMember> classmates;
  final int classmateCount;
}
