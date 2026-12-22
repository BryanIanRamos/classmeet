import '../../models/groups.dart';
import 'quiz_samples.dart';

/// Id of CF12's group.
const ite13SquadId = 'ite13-review-squad';

/// Id of CF13's lobby ("ITE 13 · Week 1 to 4 · 15 questions").
const sampleBattleLobbyId = 'battle-ite13-midterms';

/// Id of CSC 120 Lab Buddies' lobby ("battle tonight").
const csc120BattleLobbyId = 'battle-csc120-tonight';

/// CF11 "Your groups".
const sampleGroups = [
  StudyGroup(
    id: ite13SquadId,
    name: 'ITE 13 Review Squad',
    code: 'SQUAD-4821',
    memberCount: 5,
    newThreads: 2,
  ),
  StudyGroup(
    id: 'csc120-lab-buddies',
    name: 'CSC 120 Lab Buddies',
    code: 'LABS-1207',
    memberCount: 8,
    note: 'battle tonight',
  ),
  StudyGroup(
    id: 'purposive-comm',
    name: 'Purposive Comm',
    code: 'PCOM-0311',
    memberCount: 4,
  ),
];

/// A group "Join with code" finds that the student is not in yet.
const joinableGroup = StudyGroup(
  id: 'ds-study-circle',
  name: 'DS Study Circle',
  code: 'CIRCLE-2026',
  memberCount: 6,
);

/// CF12's topic split.
const squadSplit = TopicSplit(
  title: 'Topic split for Midterms',
  rows: [
    TopicAssignment(topic: 'Week 1 to 2', assignee: 'Ara'),
    TopicAssignment(topic: 'Week 3', assignee: 'Eya'),
    TopicAssignment(topic: 'Week 4', assignee: 'Joshua'),
    TopicAssignment(topic: 'Week 5', assignee: TopicAssignment.you),
  ],
);

/// CF12's threads, newest first, and their messages (the first message
/// is the thread's title; the replies match each thread's count).
({List<GroupThread> threads, Map<String, List<GroupMessage>> messages})
squadThreads(DateTime now) {
  DateTime ago(Duration d) => now.subtract(d);
  GroupMessage m(String id, String author, String text, Duration before) =>
      GroupMessage(
        id: id,
        author: author,
        text: text,
        sentAt: ago(before),
        isYou: author == TopicAssignment.you,
      );

  final messages = <String, List<GroupMessage>>{
    'thread-week3-slides': [
      m('m1', 'Eya', 'Who has the Week 3 slides?', const Duration(hours: 5)),
      m(
        'm2',
        'Ara',
        'I have them, uploading to Files now.',
        const Duration(hours: 4),
      ),
      m(
        'm3',
        'Joshua',
        'Thanks! Slide 12 is the one on storage.',
        const Duration(hours: 2),
      ),
      m(
        'm4',
        TopicAssignment.you,
        'Got it, thanks Ara.',
        const Duration(hours: 1),
      ),
    ],
    'thread-battle-friday': [
      m('m1', 'Joshua', 'Battle Friday 8 PM?', const Duration(hours: 9)),
      m('m2', 'Ara', "I'm in.", const Duration(hours: 8)),
      m('m3', 'Eya', 'Same. Week 1 to 4?', const Duration(hours: 7)),
      m(
        'm4',
        'Joshua',
        'Yes, 15 questions, 20 seconds each.',
        const Duration(hours: 6),
      ),
      m('m5', TopicAssignment.you, 'Count me in.', const Duration(hours: 5)),
      m('m6', 'Ara', 'Mixed question types please.', const Duration(hours: 4)),
      m(
        'm7',
        'Joshua',
        'The lobby is up under Battles.',
        const Duration(hours: 3),
      ),
    ],
    'thread-binary-13': [
      m('m1', 'Ara', 'Hard question: binary of 13', const Duration(days: 2)),
      m('m2', 'Eya', 'Is it 1101?', const Duration(days: 1, hours: 20)),
      m('m3', 'Ara', 'Yes! 8 + 4 + 1.', const Duration(days: 1, hours: 12)),
      m(
        'm4',
        'Joshua',
        'I always forget the 2s place is 0 there.',
        const Duration(days: 1, hours: 4),
      ),
      m(
        'm5',
        'Eya',
        'Write the place values first: 8 4 2 1.',
        const Duration(days: 1),
      ),
    ],
  };
  GroupThread t(String id, String title) {
    final list = messages[id]!;
    return GroupThread(
      id: id,
      title: title,
      author: list.first.author,
      replies: list.length - 1,
      lastActivity: list.last.sentAt,
    );
  }

  return (
    threads: [
      t('thread-week3-slides', 'Who has the Week 3 slides?'),
      t('thread-battle-friday', 'Battle Friday 8 PM?'),
      t('thread-binary-13', 'Hard question: binary of 13'),
    ],
    messages: messages,
  );
}

/// CF12 "Files" (not drawn, GAP-68): two reader pages.
List<GroupFile> squadFiles(DateTime now) => [
  GroupFile(
    id: 'file-week3-slides',
    title: 'Week 3: Hardware slides',
    sharedBy: 'Ara',
    sharedAt: now.subtract(const Duration(hours: 4)),
    materialId: 'week-3',
  ),
  GroupFile(
    id: 'file-number-systems',
    title: 'Week 2: Number Systems notes',
    sharedBy: 'Joshua',
    sharedAt: now.subtract(const Duration(days: 3)),
    materialId: 'week-2',
  ),
];

/// The next Friday at 8 PM ("Battle Friday 8 PM?"), today when it is
/// Friday before 8 PM.
DateTime nextFridayEvening(DateTime now) {
  final today = DateTime(now.year, now.month, now.day, 20);
  final days = (DateTime.friday - now.weekday) % 7;
  final friday = today.add(Duration(days: days));
  return friday.isAfter(now) ? friday : friday.add(const Duration(days: 7));
}

/// CF13's lobby: three ready, one invite out.
const sampleBattleLobby = BattleLobby(
  id: sampleBattleLobbyId,
  quizId: sampleQuizId,
  subject: 'ITE 13',
  scope: 'Week 1 to 4',
  players: [
    BattlePlayer(
      name: TopicAssignment.you,
      state: BattlePlayerState.ready,
      isYou: true,
    ),
    BattlePlayer(
      name: 'Ara',
      state: BattlePlayerState.ready,
      personId: 'ara-dela-cruz',
    ),
    BattlePlayer(
      name: 'Eya',
      state: BattlePlayerState.ready,
      personId: 'eya-santos',
    ),
    BattlePlayer(name: 'Joshua', personId: 'joshua-reyes'),
  ],
);

/// CSC 120 Lab Buddies' battle tonight.
const csc120BattleLobby = BattleLobby(
  id: csc120BattleLobbyId,
  quizId: sampleQuizId,
  subject: 'CSC 120',
  scope: 'Loops and arrays',
  questions: 10,
  secondsEach: 30,
  players: [
    BattlePlayer(name: TopicAssignment.you, isYou: true),
    BattlePlayer(
      name: 'Miguel',
      state: BattlePlayerState.ready,
      personId: 'miguel-tan',
    ),
    BattlePlayer(
      name: 'Kim',
      state: BattlePlayerState.ready,
      personId: 'kim-navarro',
    ),
  ],
);
