import '../models/rush_room.dart';

/// Semester Rush rooms (D-36): the host opens a room on a quiz, invites
/// friends or shares the code, fills seats with computer classmates, and
/// starts once everyone in is ready. Calls on an unknown room, or a host's
/// call from a guest, throw a `RepositoryException`.
///
/// Until the backend (D-18, D-23) the rooms live on this phone and the fake
/// plays the other people: friends answer invites after a few seconds and
/// get ready by themselves.
abstract interface class RushRoomRepository {
  /// Opens a room on [quizId] with the student as host (ready).
  Future<RushRoom> createRoom({
    required String quizId,
    required String quizTitle,
    required RushLength length,
  });

  /// Joins the room [code] (capitals, no spaces) as not ready. Throws when
  /// no open room has that code, or when it is full.
  Future<RushRoom> joinRoom(String code);

  /// The room [code] now and after each change.
  Stream<RushRoom> watchRoom(String code);

  /// Host: holds a seat for [personId] and sends them an invite.
  Future<RushRoom> invite(String code, String personId);

  /// Host: a computer classmate at [level] takes a free seat.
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
}
