/// Friends (v2 Classes and friends, CF8–CF9): who is studying now, friend
/// requests, people to add and the student's own friend code.
library;

/// What a friend is doing (CF8 "Studying now").
enum FriendStatus {
  /// "Reviewing ITE 13": the row offers "Challenge".
  studying,

  /// "Playing Reviewer Quest · Chapter 2": "Challenge".
  playing,

  /// "Finished the Week 3 topic": "Cheer".
  finished,

  /// Not studying now: listed under all friends, without an action.
  away;

  /// Whether the friend shows under "Studying now".
  bool get isActive => this != away;

  /// Whether the row offers "Challenge" (else "Cheer" when active).
  bool get canChallenge => this == studying || this == playing;
}

/// A friend with what they are doing.
final class Friend {
  const Friend({
    required this.id,
    required this.name,
    this.status = FriendStatus.away,
    this.activity = '',
    this.streakDays = 0,
    this.cheered = false,
  });

  final String id;
  final String name;
  final FriendStatus status;

  /// "Reviewing ITE 13", "Finished the Week 3 topic", "Studied yesterday".
  final String activity;

  /// "12-day streak"; 0 shows none.
  final int streakDays;

  /// Whether the student already cheered this friend's finish.
  final bool cheered;

  Friend copyWith({
    String? id,
    String? name,
    FriendStatus? status,
    String? activity,
    int? streakDays,
    bool? cheered,
  }) => Friend(
    id: id ?? this.id,
    name: name ?? this.name,
    status: status ?? this.status,
    activity: activity ?? this.activity,
    streakDays: streakDays ?? this.streakDays,
    cheered: cheered ?? this.cheered,
  );
}

/// Someone who asked to be friends (CF8 "Friend requests (2)").
final class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.name,
    this.caption = '',
  });

  final String id;
  final String name;

  /// "BSIT 1 · 3 mutual friends".
  final String caption;

  FriendRequest copyWith({String? id, String? name, String? caption}) =>
      FriendRequest(
        id: id ?? this.id,
        name: name ?? this.name,
        caption: caption ?? this.caption,
      );
}

/// A student to add (CF9 "From your class", a username search, a scanned
/// code).
final class PersonSuggestion {
  const PersonSuggestion({
    required this.id,
    required this.name,
    required this.username,
    this.caption = '',
    this.requested = false,
  });

  final String id;
  final String name;

  /// "@kim.n", the friend code.
  final String username;

  /// "BSIT 2A · 3 mutual friends", "BSIT 2A · same class code".
  final String caption;

  /// Whether the student already sent a request ("Add" → "Requested").
  final bool requested;

  PersonSuggestion copyWith({
    String? id,
    String? name,
    String? username,
    String? caption,
    bool? requested,
  }) => PersonSuggestion(
    id: id ?? this.id,
    name: name ?? this.name,
    username: username ?? this.username,
    caption: caption ?? this.caption,
    requested: requested ?? this.requested,
  );
}

/// CF9 "From your class (ITE 13)": classmates who are not friends yet.
final class FriendSuggestions {
  const FriendSuggestions({required this.classTitle, this.people = const []});

  /// "ITE 13".
  final String classTitle;
  final List<PersonSuggestion> people;

  FriendSuggestions copyWith({
    String? classTitle,
    List<PersonSuggestion>? people,
  }) => FriendSuggestions(
    classTitle: classTitle ?? this.classTitle,
    people: people ?? this.people,
  );
}
