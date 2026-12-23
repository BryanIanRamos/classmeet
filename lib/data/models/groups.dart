/// Study groups (v2 Classes and friends, CF11–CF13): the student's groups,
/// a group's room (topic split, threads, files, battles), thread messages
/// and the quiz battle lobby.
library;

/// A study group (CF11 "Your groups").
final class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.name,
    required this.code,
    this.memberCount = 1,
    this.newThreads = 0,
    this.note,
  });

  final String id;

  /// "ITE 13 Review Squad".
  final String name;

  /// The code others join with ("Join with code").
  final String code;
  final int memberCount;

  /// "2 new threads".
  final int newThreads;

  /// "battle tonight".
  final String? note;

  StudyGroup copyWith({
    String? id,
    String? name,
    String? code,
    int? memberCount,
    int? newThreads,
    String? note,
  }) => StudyGroup(
    id: id ?? this.id,
    name: name ?? this.name,
    code: code ?? this.code,
    memberCount: memberCount ?? this.memberCount,
    newThreads: newThreads ?? this.newThreads,
    note: note ?? this.note,
  );
}

/// One row of a topic split: "Week 1 to 2" · "Ara".
final class TopicAssignment {
  const TopicAssignment({required this.topic, required this.assignee});

  final String topic;

  /// A first name, or "You".
  final String assignee;

  static const you = 'You';

  TopicAssignment copyWith({String? topic, String? assignee}) =>
      TopicAssignment(
        topic: topic ?? this.topic,
        assignee: assignee ?? this.assignee,
      );
}

/// CF12 "Topic split for Midterms": who reviews what.
final class TopicSplit {
  const TopicSplit({required this.title, this.rows = const []});

  final String title;
  final List<TopicAssignment> rows;

  TopicSplit copyWith({String? title, List<TopicAssignment>? rows}) =>
      TopicSplit(title: title ?? this.title, rows: rows ?? this.rows);
}

/// A thread in a group (CF12 "Who has the Week 3 slides?" · Eya · 3
/// replies · 1h).
final class GroupThread {
  const GroupThread({
    required this.id,
    required this.title,
    required this.author,
    required this.lastActivity,
    this.replies = 0,
  });

  final String id;
  final String title;

  /// A first name, or "You".
  final String author;
  final int replies;

  /// When the last message came in ("1h").
  final DateTime lastActivity;

  GroupThread copyWith({
    String? id,
    String? title,
    String? author,
    int? replies,
    DateTime? lastActivity,
  }) => GroupThread(
    id: id ?? this.id,
    title: title ?? this.title,
    author: author ?? this.author,
    replies: replies ?? this.replies,
    lastActivity: lastActivity ?? this.lastActivity,
  );
}

/// A message in a thread; the first one opens it.
final class GroupMessage {
  const GroupMessage({
    required this.id,
    required this.author,
    required this.text,
    required this.sentAt,
    this.isYou = false,
  });

  final String id;
  final String author;
  final String text;
  final DateTime sentAt;
  final bool isYou;

  GroupMessage copyWith({
    String? id,
    String? author,
    String? text,
    DateTime? sentAt,
    bool? isYou,
  }) => GroupMessage(
    id: id ?? this.id,
    author: author ?? this.author,
    text: text ?? this.text,
    sentAt: sentAt ?? this.sentAt,
    isYou: isYou ?? this.isYou,
  );
}

/// A file shared in a group (CF12 "Files").
final class GroupFile {
  const GroupFile({
    required this.id,
    required this.title,
    required this.sharedBy,
    required this.sharedAt,
    this.materialId,
  });

  final String id;

  /// "Week 3 slides".
  final String title;
  final String sharedBy;
  final DateTime sharedAt;

  /// The reader page it opens, when there is one.
  final String? materialId;

  GroupFile copyWith({
    String? id,
    String? title,
    String? sharedBy,
    DateTime? sharedAt,
    String? materialId,
  }) => GroupFile(
    id: id ?? this.id,
    title: title ?? this.title,
    sharedBy: sharedBy ?? this.sharedBy,
    sharedAt: sharedAt ?? this.sharedAt,
    materialId: materialId ?? this.materialId,
  );
}

/// A quiz battle set up in a group (CF12 "Battles"); opens its lobby.
final class GroupBattle {
  const GroupBattle({
    required this.lobbyId,
    required this.title,
    required this.startsAt,
  });

  final String lobbyId;

  /// "ITE 13 · Week 1 to 4".
  final String title;
  final DateTime startsAt;

  GroupBattle copyWith({String? lobbyId, String? title, DateTime? startsAt}) =>
      GroupBattle(
        lobbyId: lobbyId ?? this.lobbyId,
        title: title ?? this.title,
        startsAt: startsAt ?? this.startsAt,
      );
}

/// Everything in a group's room (CF12).
final class GroupRoom {
  const GroupRoom({
    required this.group,
    this.split,
    this.threads = const [],
    this.files = const [],
    this.battles = const [],
  });

  final StudyGroup group;
  final TopicSplit? split;

  /// Newest activity first.
  final List<GroupThread> threads;
  final List<GroupFile> files;
  final List<GroupBattle> battles;

  GroupRoom copyWith({
    StudyGroup? group,
    TopicSplit? split,
    List<GroupThread>? threads,
    List<GroupFile>? files,
    List<GroupBattle>? battles,
  }) => GroupRoom(
    group: group ?? this.group,
    split: split ?? this.split,
    threads: threads ?? this.threads,
    files: files ?? this.files,
    battles: battles ?? this.battles,
  );
}

/// Whether a player in a lobby is in ("Ready") or still invited ("Waiting…
/// · Invite sent").
enum BattlePlayerState { ready, invited }

/// A seat in a quiz battle lobby (CF13).
final class BattlePlayer {
  const BattlePlayer({
    required this.name,
    this.state = BattlePlayerState.invited,
    this.isYou = false,
    this.personId,
  });

  /// A first name, or "You".
  final String name;
  final BattlePlayerState state;
  final bool isYou;

  /// Who it is, for the battle's room invite; null for the student.
  final String? personId;

  BattlePlayer copyWith({
    String? name,
    BattlePlayerState? state,
    bool? isYou,
    String? personId,
  }) => BattlePlayer(
    name: name ?? this.name,
    state: state ?? this.state,
    isYou: isYou ?? this.isYou,
    personId: personId ?? this.personId,
  );
}

/// CF13 "Quiz battle": "ITE 13 · Week 1 to 4 · 15 questions", the players
/// and the settings ("15 questions", "20 sec each", "Mixed types").
final class BattleLobby {
  const BattleLobby({
    required this.id,
    required this.quizId,
    required this.subject,
    required this.scope,
    this.questions = 15,
    this.secondsEach = 20,
    this.typesLabel = 'Mixed types',
    this.players = const [],
  });

  final String id;

  /// The quiz the battle asks from.
  final String quizId;

  /// "ITE 13".
  final String subject;

  /// "Week 1 to 4".
  final String scope;
  final int questions;
  final int secondsEach;
  final String typesLabel;
  final List<BattlePlayer> players;

  int get readyCount =>
      players.where((p) => p.state == BattlePlayerState.ready).length;

  /// Who a Quiz Battle (one on one, D-37) is played against: the first
  /// ready classmate, else the first invited; null when there is none.
  BattlePlayer? get rival {
    final others = [
      for (final p in players)
        if (!p.isYou && p.personId != null) p,
    ];
    for (final p in others) {
      if (p.state == BattlePlayerState.ready) return p;
    }
    return others.isEmpty ? null : others.first;
  }

  BattleLobby copyWith({
    String? id,
    String? quizId,
    String? subject,
    String? scope,
    int? questions,
    int? secondsEach,
    String? typesLabel,
    List<BattlePlayer>? players,
  }) => BattleLobby(
    id: id ?? this.id,
    quizId: quizId ?? this.quizId,
    subject: subject ?? this.subject,
    scope: scope ?? this.scope,
    questions: questions ?? this.questions,
    secondsEach: secondsEach ?? this.secondsEach,
    typesLabel: typesLabel ?? this.typesLabel,
    players: players ?? this.players,
  );
}
