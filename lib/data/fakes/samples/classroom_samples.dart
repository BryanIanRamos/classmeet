import '../../models/classroom.dart';
import '../../models/study_class.dart';
import 'quiz_samples.dart';

/// The ITE13 classroom (v2 CF2–CF6). The class and its teacher stay v1's
/// (D-27: "Introduction to Computing", Prof. Rhea Santos, "Ma'am Santos" →
/// "Prof. Santos"); the posts, materials, quizzes and classmates are the
/// designs' copy. Times are relative to [now], so "2h ago" and "Due tonight"
/// read as drawn whenever the app runs.
const ite13 = 'ite13';

/// Ids the posts and screens link to.
const ite13ReviewerId = 'ite13-reviewer-1nf-3nf';
const ite13RecapQuizId = 'ite13-recap-normalization';
const ite13Quiz4Id = 'ite13-quiz-4';
const ite13Quiz3Id = 'ite13-quiz-3';

/// CF2's two posts.
List<ClassPost> ite13Posts(DateTime now) => [
  ClassPost(
    id: 'ite13-post-midterm',
    classId: ite13,
    author: 'Prof. Santos',
    postedAt: now.subtract(const Duration(hours: 2)),
    text:
        'Midterm covers Weeks 1–6. I uploaded a reviewer for normalization '
        'in Materials.',
    materialId: ite13ReviewerId,
  ),
  ClassPost(
    id: 'ite13-post-quiz3',
    classId: ite13,
    author: 'Prof. Santos',
    postedAt: now.subtract(const Duration(days: 1)),
    text:
        'Quiz 3 results are out. Class average is 78%. Review the 3 items '
        'most of you missed.',
    reviewQuizId: ite13Quiz3Id,
  ),
];

/// CF3's materials: Week 6, then Week 5.
const ite13Materials = [
  ClassMaterial(
    id: 'ite13-slides-normalization',
    classId: ite13,
    week: 6,
    weekTopic: 'Normalization',
    title: 'Lecture slides: Normalization',
    kind: ClassMaterialKind.slides,
    pages: 24,
    isNew: true,
  ),
  ClassMaterial(
    id: ite13ReviewerId,
    classId: ite13,
    week: 6,
    weekTopic: 'Normalization',
    title: 'Reviewer: 1NF to 3NF',
    kind: ClassMaterialKind.reviewer,
    readMinutes: 12,
    // The reader opens it (`classReviewerMaterials`, `sampleSections`).
    studyMaterialId: ite13ReviewerId,
  ),
  ClassMaterial(
    id: 'ite13-slides-er',
    classId: ite13,
    week: 5,
    weekTopic: 'ER diagrams',
    title: 'Lecture slides: ER diagrams',
    kind: ClassMaterialKind.slides,
    pages: 31,
    isRead: true,
  ),
  ClassMaterial(
    id: 'ite13-practice-cardinality',
    classId: ite13,
    week: 5,
    weekTopic: 'ER diagrams',
    title: 'Practice set: Cardinality',
    kind: ClassMaterialKind.practiceSet,
    itemCount: 10,
    bestPercent: 80,
  ),
];

/// CF4's quizzes, in its order. The recap is due tonight, Quiz 4 on the
/// next Friday (CF5 "Due Fri, Oct 10, 11:59 PM"), and Long quiz 2 closed
/// last week.
List<ClassQuiz> ite13Quizzes(DateTime now) {
  final tonight = DateTime(now.year, now.month, now.day, 23, 59);
  final daysToFriday = (DateTime.friday - now.weekday - 1) % 7 + 1;
  return [
    ClassQuiz(
      id: ite13RecapQuizId,
      classId: ite13,
      title: 'Recap quiz: Normalization',
      mode: ClassQuizMode.practice,
      status: ClassQuizStatus.toDo,
      // Only Quiz 4 has questions (GAP-61): the recap plays them too.
      quizId: normalizationQuizId,
      itemCount: 5,
      dueAt: tonight,
    ),
    ClassQuiz(
      id: ite13Quiz4Id,
      classId: ite13,
      title: 'Quiz 4: Normalization',
      mode: ClassQuizMode.graded,
      status: ClassQuizStatus.toDo,
      quizId: normalizationQuizId,
      itemCount: 20,
      timeLimit: const Duration(minutes: 30),
      attempts: 1,
      dueAt: tonight.add(Duration(days: daysToFriday)),
    ),
    const ClassQuiz(
      id: ite13Quiz3Id,
      classId: ite13,
      title: 'Quiz 3: ER diagrams',
      mode: ClassQuizMode.graded,
      status: ClassQuizStatus.done,
      itemCount: 20,
      score: 18,
      answersUnlocked: true,
    ),
    const ClassQuiz(
      id: 'ite13-practice-sql',
      classId: ite13,
      title: 'Practice set: SQL basics',
      mode: ClassQuizMode.practice,
      status: ClassQuizStatus.done,
      bestPercent: 80,
    ),
    ClassQuiz(
      id: 'ite13-long-quiz-2',
      classId: ite13,
      title: 'Long quiz 2',
      mode: ClassQuizMode.graded,
      status: ClassQuizStatus.missed,
      closedAt: tonight.subtract(const Duration(days: 6)),
    ),
  ];
}

/// CF6's people.
const ite13Roster = ClassRoster(
  teacher: ClassMember(
    id: 'rhea-santos',
    name: 'Prof. Rhea Santos',
    caption: 'Teacher · CSU',
    isTeacher: true,
  ),
  classmates: [
    ClassMember(
      id: 'ara-dela-cruz',
      name: 'Ara Dela Cruz',
      caption: 'BSIT 2A',
      friendship: Friendship.friends,
    ),
    ClassMember(id: 'kim-navarro', name: 'Kim Navarro', caption: 'BSIT 2A'),
    ClassMember(id: 'paolo-reyes', name: 'Paolo Reyes', caption: 'BSIT 2A'),
    ClassMember(
      id: 'jasmine-uy',
      name: 'Jasmine Uy',
      caption: 'BSIT 2A',
      friendship: Friendship.requested,
    ),
    ClassMember(id: 'miguel-tan', name: 'Miguel Tan', caption: 'BSIT 2A'),
  ],
  classmateCount: 38,
);

/// "Prof. Joshua Bete" → "Prof. Bete", as a post signs it.
String shortTeacherName(String teacher) {
  final words = teacher.split(' ');
  return words.length < 3 ? teacher : '${words.first} ${words.last}';
}

/// The stream of a class without designed content: one welcome post.
/// Provisional (GAP-58).
List<ClassPost> welcomePosts(StudyClass studyClass, DateTime now) => [
  ClassPost(
    id: '${studyClass.id}-post-welcome',
    classId: studyClass.id,
    author: shortTeacherName(studyClass.teacher),
    postedAt: now.subtract(const Duration(days: 3)),
    text:
        'Welcome to ${studyClass.title}! Materials and quizzes show up here '
        'as the term goes on.',
  ),
];

/// The people of a class without designed content: its teacher alone.
/// Provisional (GAP-58).
ClassRoster teacherOnlyRoster(StudyClass studyClass) => ClassRoster(
  teacher: ClassMember(
    id: '${studyClass.id}-teacher',
    name: studyClass.teacher,
    caption: 'Teacher',
    isTeacher: true,
  ),
  classmates: const [],
  classmateCount: 0,
);
