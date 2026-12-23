import '../../models/people.dart';
import '../../models/profile.dart';
import '../../models/sharing.dart';
import 'friends_samples.dart';
import 'profile_samples.dart';
import 'quiz_samples.dart';

/// A student (or teacher) of the sample world (D-35).
typedef SamplePerson = ({
  String id,
  String name,
  String handle,
  String program,
  int bestStreakDays,
});

/// The school everyone in the sample world goes to.
const samplePeopleSchool = 'CSU';

/// Everyone the people fake knows: the student, their friends (CF8), the
/// requests and classmates (CF9, same ids and handles), and the owners of
/// the shared materials (Ara Matias, Joshua Bete, Prof. Rhea Santos).
final List<SamplePerson> samplePersons = [
  (
    id: sampleUser.id,
    name: sampleUser.username,
    handle: sampleFriendCode,
    program: sampleUser.programLabel,
    bestStreakDays: sampleProfileSummary.bestStreakDays,
  ),
  (
    id: 'ara-dela-cruz',
    name: 'Ara Dela Cruz',
    handle: '@ara.dc',
    program: 'BSIT 2A',
    bestStreakDays: 12,
  ),
  (
    id: 'joshua-reyes',
    name: 'Joshua Reyes',
    handle: '@joshua.r',
    program: 'BSIT 2A',
    bestStreakDays: 5,
  ),
  (
    id: 'eya-santos',
    name: 'Eya Santos',
    handle: '@eya.s',
    program: 'BSIT 2A',
    bestStreakDays: 8,
  ),
  (
    id: 'jomar-villanueva',
    name: 'Jomar Villanueva',
    handle: '@jomar.v',
    program: 'BSIT 2A',
    bestStreakDays: 2,
  ),
  (
    id: 'bea-lim',
    name: 'Bea Lim',
    handle: '@bea.l',
    program: 'BSIT 2B',
    bestStreakDays: 0,
  ),
  (
    id: 'mika-ramos',
    name: 'Mika Ramos',
    handle: '@mika.r',
    program: 'BSIT 1',
    bestStreakDays: 3,
  ),
  (
    id: 'leo-santos',
    name: 'Leo Santos',
    handle: '@leo.s',
    program: 'BSCS 1',
    bestStreakDays: 1,
  ),
  (
    id: 'kim-navarro',
    name: 'Kim Navarro',
    handle: '@kim.n',
    program: 'BSIT 2A',
    bestStreakDays: 6,
  ),
  (
    id: 'miguel-tan',
    name: 'Miguel Tan',
    handle: '@miguel.t',
    program: 'BSIT 2A',
    bestStreakDays: 4,
  ),
  (
    id: 'paolo-reyes',
    name: 'Paolo Reyes',
    handle: '@paolo.r',
    program: 'BSIT 2A',
    bestStreakDays: 0,
  ),
  (
    id: 'carla-mendoza',
    name: 'Carla Mendoza',
    handle: '@carla.m',
    program: 'BSCS 2B',
    bestStreakDays: 9,
  ),
  (
    id: araMatiasId,
    name: 'Ara Matias',
    handle: '@ara.m',
    program: 'BSCS 3A',
    bestStreakDays: 34,
  ),
  (
    id: joshuaBeteId,
    name: 'Joshua Bete',
    handle: '@joshua.b',
    program: 'BSIT 3B',
    bestStreakDays: 15,
  ),
  (
    id: rheaSantosId,
    name: 'Prof. Rhea Santos',
    handle: '@prof.rhea',
    program: 'Instructor',
    bestStreakDays: 0,
  ),
];

/// The owners of the shared materials (`StudyMaterial.ownerId`).
const araMatiasId = 'ara-matias';
const joshuaBeteId = 'joshua-bete';
const rheaSantosId = 'rhea-santos';

/// Who follows whom: a person's id → the ids they follow. Ara Matias's
/// "Following" holds someone the student follows (Prof. Rhea) and two the
/// student doesn't (Joshua Bete, Leo Santos), to follow from her list.
final Map<String, List<String>> sampleFollows = {
  sampleUser.id: ['ara-dela-cruz', araMatiasId, rheaSantosId],
  'ara-dela-cruz': [sampleUser.id, araMatiasId, rheaSantosId, 'eya-santos'],
  'joshua-reyes': [sampleUser.id, rheaSantosId],
  'eya-santos': [sampleUser.id, joshuaBeteId, rheaSantosId],
  'jomar-villanueva': [rheaSantosId],
  'bea-lim': [rheaSantosId],
  'mika-ramos': [sampleUser.id],
  'leo-santos': [joshuaBeteId],
  'kim-navarro': [sampleUser.id, araMatiasId, rheaSantosId],
  'miguel-tan': [araMatiasId],
  'paolo-reyes': [araMatiasId],
  'carla-mendoza': [araMatiasId],
  araMatiasId: [rheaSantosId, joshuaBeteId, 'leo-santos'],
  joshuaBeteId: [araMatiasId, 'carla-mendoza'],
};

/// What other people shared by link, newest first; each opens on this
/// phone (a reviewer has reader content, a quiz and a deck are served by
/// id). The student's own shares live in the sharing fake's settings.
/// Ara Dela Cruz and Joshua Reyes are the student's friends (D-43).
const List<SharedWork> sampleSharedWorks = [
  SharedWork(
    ownerId: 'ara-dela-cruz',
    kind: SharedKind.reviewer,
    itemId: 'binary-hex-cheat-sheet',
    title: 'Binary and Hex Cheat Sheet',
    code: 'R5BH',
    classCode: 'ITE13',
    itemCount: 4,
  ),
  SharedWork(
    ownerId: 'ara-dela-cruz',
    kind: SharedKind.quiz,
    itemId: networkingBasicsQuizId,
    title: 'Networking Basics Quiz',
    code: 'Q6NB',
    classCode: 'ITE13',
    itemCount: 5,
  ),
  SharedWork(
    ownerId: 'ara-dela-cruz',
    kind: SharedKind.flashcards,
    itemId: 'os-terms-flashcards',
    title: 'Operating System Terms',
    code: 'F3OS',
    itemCount: 6,
  ),
  SharedWork(
    ownerId: 'joshua-reyes',
    kind: SharedKind.reviewer,
    itemId: 'sql-joins-notes',
    title: 'SQL Joins Notes',
    code: 'R8SJ',
    classCode: 'ITE13',
    itemCount: 6,
  ),
  SharedWork(
    ownerId: araMatiasId,
    kind: SharedKind.reviewer,
    itemId: 'data-structures-algorithms',
    title: 'Data Structures and Algorithms',
    code: 'R7DA',
    itemCount: 18,
  ),
  SharedWork(
    ownerId: joshuaBeteId,
    kind: SharedKind.reviewer,
    itemId: 'visual-computing-fundamentals',
    title: 'Visual Computing Fundamentals',
    code: 'R3VC',
    classCode: 'CSC126',
    itemCount: 32,
  ),
  SharedWork(
    ownerId: rheaSantosId,
    kind: SharedKind.reviewer,
    itemId: 'week-3',
    title: 'Week 3: Hardware',
    code: 'W3HW',
    classCode: 'ITE13',
    itemCount: 10,
  ),
  SharedWork(
    ownerId: rheaSantosId,
    kind: SharedKind.reviewer,
    itemId: 'week-1',
    title: 'Week 1: Computer Basics',
    code: 'W1CB',
    classCode: 'ITE13',
    itemCount: 12,
  ),
];

/// [person] as a row or credit: "BSCS 3A · CSU", [PersonBrief.isMe] for
/// the student.
PersonBrief briefOf(SamplePerson person) => PersonBrief(
  id: person.id,
  name: person.name,
  handle: person.handle,
  caption: [
    person.program,
    samplePeopleSchool,
  ].where((p) => p.isNotEmpty).join(' · '),
  isMe: person.id == sampleUser.id,
);

/// The signed-in student as a sample person (D-46): [profile]'s name and
/// program over the sample handle and best streak.
SamplePerson personOfProfile(UserProfile profile) => (
  id: profile.id,
  name: profile.username,
  handle: sampleFriendCode,
  program: profile.programLabel,
  bestStreakDays: sampleProfileSummary.bestStreakDays,
);

/// The sample person with [id], or null.
SamplePerson? samplePersonOf(String id) {
  for (final person in samplePersons) {
    if (person.id == id) return person;
  }
  return null;
}
