/// What kind of quest it is (8, 14).
enum QuestKind { daily, milestone, survey }

/// Where a quest stands (14): the button shows "Reward claimed" etc.
enum QuestStatus { available, completed, claimed, locked }

/// A quest that earns study points (8 "Earn study points", 14 daily quests;
/// never Talons, which are paid only, D-33).
final class Quest {
  const Quest({
    required this.id,
    required this.title,
    required this.kind,
    required this.rewardStudyPoints,
    this.done = 0,
    this.total = 0,
    this.status = QuestStatus.available,
    this.resetsAt,
    this.availableUntil,
    this.durationMinutes,
  });

  final String id;
  final String title;
  final QuestKind kind;
  final int rewardStudyPoints;

  /// "6 of 7 days completed" is done 6, total 7.
  final int done;
  final int total;
  final QuestStatus status;

  /// "Resets at midnight" / "Resets tomorrow".
  final DateTime? resetsAt;

  /// "Available until Sunday".
  final DateTime? availableUntil;

  /// "1 minute" on the survey quest.
  final int? durationMinutes;

  /// 0 when [total] is 0, clamped to 0..1.
  double get fraction => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);

  /// Steps left, never below 0.
  int get remaining => total > done ? total - done : 0;

  Quest copyWith({
    String? id,
    String? title,
    QuestKind? kind,
    int? rewardStudyPoints,
    int? done,
    int? total,
    QuestStatus? status,
    DateTime? resetsAt,
    DateTime? availableUntil,
    int? durationMinutes,
  }) {
    return Quest(
      id: id ?? this.id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      rewardStudyPoints: rewardStudyPoints ?? this.rewardStudyPoints,
      done: done ?? this.done,
      total: total ?? this.total,
      status: status ?? this.status,
      resetsAt: resetsAt ?? this.resetsAt,
      availableUntil: availableUntil ?? this.availableUntil,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }
}
