/// Semester Rush rooms (D-36): where friends gather online before a match,
/// and the settings the room shares. The match itself is played by the
/// game's rules (`semester_rush_rules.dart`), which re-export [RushLength]
/// and [RushLevel].
library;

/// How long a match runs: rounds, and how many of the last ones are
/// Finals week.
enum RushLength {
  quick('Quick', 8, 2),
  full('Full', 12, 3);

  const RushLength(this.label, this.rounds, this.finalsRounds);

  final String label;
  final int rounds;
  final int finalsRounds;

  /// [round] (from 1) is in Finals week.
  bool isFinals(int round) => round > rounds - finalsRounds;
}

/// How well a computer classmate answers: its chance of a right answer on
/// Medium (the rules make Easy a bit likelier and Hard less likely).
enum RushLevel {
  freshman('Freshman', 0.55),
  sophomore('Sophomore', 0.70),
  senior('Senior', 0.85);

  const RushLevel(this.label, this.accuracy);

  final String label;
  final double accuracy;
}

/// Where a room is.
enum RushRoomStatus {
  /// Gathering players; the host can start.
  open,

  /// The match is on.
  playing,

  /// The match ended; the host can play again with the same room.
  finished,

  /// The host left or closed it.
  closed,
}

/// Where a seat's player is.
enum RushSeatState {
  /// Invited by the host, no answer yet.
  invited,

  /// Said no to the invite.
  declined,

  /// In the room, not ready yet.
  joined,

  /// Ready to start. The host and computer classmates always are.
  ready,

  /// In the match.
  playing,

  /// In the match, but missed their turns: a computer plays for them until
  /// they are back.
  away,

  /// Left the room or the match.
  left;

  /// In the room or the match (not invited, declined or gone).
  bool get isIn => switch (this) {
    joined || ready || playing || away => true,
    invited || declined || left => false,
  };
}

/// A seat in a room: a person, or a computer classmate with a [level].
final class RushSeat {
  const RushSeat({
    required this.id,
    required this.name,
    required this.state,
    this.level,
    this.isMe = false,
  });

  /// The person's id, or the computer's own (`computer-1`).
  final String id;
  final String name;
  final RushSeatState state;

  /// How a computer classmate answers; null for a person.
  final RushLevel? level;

  /// Whether this is the signed-in student's seat.
  final bool isMe;

  bool get isComputer => level != null;

  RushSeat copyWith({RushSeatState? state}) => RushSeat(
    id: id,
    name: name,
    state: state ?? this.state,
    level: level,
    isMe: isMe,
  );
}

/// A Semester Rush room: the quiz, the length, the host and the seats in
/// the order they were taken (the host first).
final class RushRoom {
  const RushRoom({
    required this.code,
    required this.quizId,
    required this.quizTitle,
    required this.length,
    required this.hostId,
    required this.seats,
    this.status = RushRoomStatus.open,
  });

  /// Players in a match, the host included.
  static const minSeats = 2;
  static const maxSeats = 6;

  /// Five capitals and digits, without the look-alikes 0, O, 1 and I.
  final String code;
  final String quizId;

  /// The quiz's title, as people who join see it.
  final String quizTitle;
  final RushLength length;
  final String hostId;
  final List<RushSeat> seats;
  final RushRoomStatus status;

  /// The seats taken or held for an invite, which count against
  /// [maxSeats].
  List<RushSeat> get taken => [
    for (final seat in seats)
      if (seat.state.isIn || seat.state == RushSeatState.invited) seat,
  ];

  /// Who is in (people and computers).
  List<RushSeat> get players => [
    for (final seat in seats)
      if (seat.state.isIn) seat,
  ];

  bool get isFull => taken.length >= maxSeats;

  RushSeat? seatOf(String id) {
    for (final seat in seats) {
      if (seat.id == id) return seat;
    }
    return null;
  }

  /// The student's seat, if they have one.
  RushSeat? get me {
    for (final seat in seats) {
      if (seat.isMe) return seat;
    }
    return null;
  }

  RushSeat get host => seatOf(hostId)!;
  bool get iAmHost => me?.id == hostId;

  /// Players ready to start.
  int get readyCount => [
    for (final seat in players)
      if (seat.state == RushSeatState.ready) seat,
  ].length;

  /// The host can start: the room is open, at least [minSeats] are in and
  /// every one of them is ready. Invites still out are dropped.
  bool get canStart =>
      status == RushRoomStatus.open &&
      players.length >= minSeats &&
      readyCount == players.length;

  RushRoom copyWith({
    RushLength? length,
    List<RushSeat>? seats,
    RushRoomStatus? status,
  }) => RushRoom(
    code: code,
    quizId: quizId,
    quizTitle: quizTitle,
    length: length ?? this.length,
    hostId: hostId,
    seats: seats ?? this.seats,
    status: status ?? this.status,
  );
}

/// An invite to a room, for the student (the Play hub's rooms card).
final class RushInvite {
  const RushInvite({
    required this.code,
    required this.fromId,
    required this.fromName,
    required this.quizTitle,
    required this.length,
  });

  final String code;

  /// The host who invited the student.
  final String fromId;
  final String fromName;
  final String quizTitle;
  final RushLength length;
}
