import '../models/rush_request.dart';
import '../models/rush_room.dart';

/// Rooms for the games with friends (D-36, D-37: Semester Rush, a Streak
/// Run race, a Quiz Battle): the host opens a room on a quiz, invites
/// friends or shares the code, fills seats with computer classmates, and
/// starts once everyone in is ready. Calls on an unknown room, or a host's
/// call from a guest, throw a `RepositoryException`.
///
/// During a match the host's phone runs it: it sends each person a
/// [RushRequest] and goes on with the [RushReply], or without one at the
/// request's limit. [request], [setAway] and [finish] are the calls of the
/// phone that runs the match.
///
/// Until the backend (D-18, D-23) the rooms live on this phone, every match
/// runs on it, and the fake plays the other people: friends answer invites
/// after a few seconds and get ready by themselves; at the table they take
/// their time, answer at their own rate, and some drift away or leave.
abstract interface class RushRoomRepository {
  /// Opens a room for [game] on [quizId] with the student as host (ready).
  Future<RushRoom> createRoom({
    required String quizId,
    required String quizTitle,
    required RushLength length,
    RoomGame game = RoomGame.semesterRush,
  });

  /// Joins the room [code] (capitals, no spaces) as not ready. Throws when
  /// no open room has that code, or when it is full.
  Future<RushRoom> joinRoom(String code);

  /// The room [code] now and after each change.
  Stream<RushRoom> watchRoom(String code);

  /// Host: holds a seat for [personId] and sends them an invite.
  Future<RushRoom> invite(String code, String personId);

  /// Host: a computer classmate at [level] takes a free seat. Throws when
  /// the game has none ([RoomGame.allowsComputers]).
  Future<RushRoom> addComputer(String code, RushLevel level);

  /// Host: takes a seat back (a computer, an invite, or a person, who
  /// leaves). The host's own seat stays.
  Future<RushRoom> removeSeat(String code, String seatId);

  /// Host: how long the match runs.
  Future<RushRoom> setLength(String code, RushLength length);

  /// A guest's Ready (the host is always ready).
  Future<RushRoom> setReady(String code, {required bool ready});

  /// The student leaves the room. When the host leaves, the room closes.
  Future<void> leave(String code);

  /// Host: starts the match. Needs [RushRoom.canStart]; invites still out
  /// are dropped and every player's seat is playing.
  Future<RushRoom> start(String code);

  /// Rooms the student is invited to and has not answered, newest first.
  Future<List<RushInvite>> fetchInvites();

  /// Says no to the invite to [code].
  Future<void> declineInvite(String code);

  /// During a match: asks [request]'s person and waits for their reply.
  /// Null when none came within [RushRequest.limit], or when they are away
  /// or gone.
  Future<RushReply?> request(String code, RushRequest request);

  /// During a match: [playerId] is away (a computer plays for them) or
  /// back.
  Future<RushRoom> setAway(String code, String playerId, {required bool away});

  /// The match is over; the room is finished.
  Future<RushRoom> finish(String code);

  /// After a match: the room opens again for another match with the same
  /// people, without those who left. Computers and the host are ready,
  /// everyone else joins again and gets ready. The host reopens it; until
  /// the backend the fake's sample hosts reopen as soon as anyone asks.
  /// Fails when the room closed or the user left it.
  Future<RushRoom> playAgain(String code);
}
