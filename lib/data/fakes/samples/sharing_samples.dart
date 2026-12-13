import '../../models/sharing.dart';
import 'quiz_samples.dart';

/// The code of the sample quiz's link ("classmeet.app/q/7HX2").
const sampleShareCode = '7HX2';

/// The link with [code]: "classmeet.app/q/7HX2" for a quiz,
/// "classmeet.app/r/R4DS" for a reviewer.
String shareLinkOf(String code, {SharedKind kind = SharedKind.quiz}) =>
    'classmeet.app/${kind.linkPath}/$code';

/// The code of the student's Data Structure reviewer's link.
const sampleReviewerShareCode = 'R4DS';

/// CF10, newest first. Only the challenge and "Week 3: Hardware" open
/// something on this device (GAP-68).
List<SharedItem> sharedWithMeSample(DateTime now) => [
  SharedItem(
    id: 'share-joshua-challenge',
    title: sampleIntroComputingQuiz.title,
    kind: SharedKind.quiz,
    from: 'Joshua',
    detail: 'ITE 13 Week 3',
    challenge: ShareChallenge(
      correct: 18,
      total: 20,
      endsAt: now.add(const Duration(days: 2)),
    ),
    targetId: sampleQuizId,
  ),
  const SharedItem(
    id: 'share-ara-ds-midterm',
    title: 'DS Midterm Practice',
    kind: SharedKind.quiz,
    from: 'Ara',
    itemCount: 40,
  ),
  const SharedItem(
    id: 'share-ite13-week3',
    title: 'Week 3: Hardware',
    kind: SharedKind.reviewer,
    from: 'ITE 13',
    fromClass: true,
    targetId: 'week-3',
  ),
  const SharedItem(
    id: 'share-eya-calculus',
    title: 'Calculus key terms',
    kind: SharedKind.flashcards,
    from: 'Eya',
    access: ShareAccess.copy,
  ),
  const SharedItem(
    id: 'share-mika-purposive',
    title: 'Purposive Comm notes',
    kind: SharedKind.reviewer,
    from: 'Mika',
  ),
];

/// CF14 for the sample quiz (the design's "Intro to C programming" is the
/// sample "Intro to Computing Quiz", INC-5): shared by link, ranking and
/// challenge on, best 17/20 (its 85%).
final sampleShareSettings = ShareSettings(
  itemId: sampleQuizId,
  title: sampleIntroComputingQuiz.title,
  classCode: sampleIntroComputingQuiz.classCode,
  itemCount: sampleIntroComputingQuiz.questionCount,
  author: 'Bryan',
  link: shareLinkOf(sampleShareCode),
  access: ShareAccess.link,
  showRanking: true,
  challengeMode: true,
  bestCorrect:
      (sampleIntroComputingQuiz.bestPercent! *
              sampleIntroComputingQuiz.questionCount /
              100)
          .round(),
);

/// The AI-generated quiz, not shared yet and never played.
final numberSystemsShareSettings = ShareSettings(
  itemId: numberSystemsQuizId,
  title: sampleNumberSystemsQuiz.title,
  classCode: sampleNumberSystemsQuiz.classCode,
  itemCount: sampleNumberSystemsQuiz.questionCount,
  author: 'Bryan',
  link: shareLinkOf('N5S2'),
);

/// The student's own reviewers (D-35): "Data Structure Reviewer" shared by
/// link, "Data Structures Reviewer" still private.
final sampleReviewerShareSettings = ShareSettings(
  itemId: 'data-structure-reviewer',
  kind: SharedKind.reviewer,
  title: 'Data Structure Reviewer',
  classCode: 'CSC126',
  itemCount: 8,
  author: 'Bryan',
  link: shareLinkOf(sampleReviewerShareCode, kind: SharedKind.reviewer),
  access: ShareAccess.link,
);
final privateReviewerShareSettings = ShareSettings(
  itemId: 'data-structures-reviewer',
  kind: SharedKind.reviewer,
  title: 'Data Structures Reviewer',
  classCode: 'CSC126',
  itemCount: 12,
  author: 'Bryan',
  link: shareLinkOf('R9DS', kind: SharedKind.reviewer),
);

/// CF15's "Top players": the sample student ties Owl_2209 on score and
/// leads on time.
const sampleTopPlayers = [
  LinkPlayer(
    rank: 1,
    name: 'Ara Dela Cruz',
    time: Duration(minutes: 4, seconds: 12),
    correct: 19,
    total: 20,
  ),
  LinkPlayer(
    rank: 2,
    name: 'Bryan',
    time: Duration(minutes: 5, seconds: 20),
    correct: 17,
    total: 20,
  ),
  LinkPlayer(
    rank: 3,
    name: 'Owl_2209',
    time: Duration(minutes: 6, seconds: 5),
    correct: 17,
    total: 20,
  ),
];

/// CF16 for the sample quiz. The design's hardest questions fit "Intro to
/// C"; these are the sample quiz's own (Q8 output devices, Q4 RAM without
/// power, Q9 long-term storage).
final sampleCreatorStats = CreatorStats(
  quizId: sampleQuizId,
  title: sampleIntroComputingQuiz.title,
  plays: 128,
  average: 0.71,
  finished: 0.88,
  helpfulComments: 42,
  hardest: const [
    HardQuestion(
      questionId: '$sampleQuizId-q8',
      number: 8,
      title: 'Input vs output devices',
      correctShare: 0.38,
      comments: 24,
    ),
    HardQuestion(
      questionId: '$sampleQuizId-q4',
      number: 4,
      title: 'RAM when the power is off',
      correctShare: 0.45,
      comments: 9,
    ),
    HardQuestion(
      questionId: '$sampleQuizId-q9',
      number: 9,
      title: 'RAM vs storage',
      correctShare: 0.52,
      comments: 6,
    ),
  ],
  showRanking: true,
);
