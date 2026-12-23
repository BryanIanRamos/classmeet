import '../models/groups.dart';

/// Study groups (v2 CF11–CF13): the student's groups, a group's room, its
/// threads and messages, and quiz battle lobbies. Calls on an unknown id
/// throw a `RepositoryException`.
abstract interface class GroupRepository {
  /// The student's groups (CF11 "Your groups"), newest activity first.
  Future<List<StudyGroup>> fetchGroups();

  /// Creates a group with the student as its only member; throws for a
  /// blank name.
  Future<StudyGroup> createGroup(String name);

  /// Joins the group with [code] (any case); throws for an unknown code.
  /// Joining a group again returns it unchanged.
  Future<StudyGroup> joinGroup(String code);

  /// A group's room (CF12): topic split, threads, files and battles.
  Future<GroupRoom> fetchRoom(String groupId);

  /// A thread's messages, oldest first.
  Future<List<GroupMessage>> fetchMessages(String groupId, String threadId);

  /// Starts a thread with [title] as its first message; throws for a blank
  /// title.
  Future<GroupThread> createThread(String groupId, String title);

  /// Adds the student's [text] to a thread; throws for a blank text.
  Future<GroupMessage> postMessage(
    String groupId,
    String threadId,
    String text,
  );

  /// A quiz battle lobby (CF13).
  Future<BattleLobby> fetchBattleLobby(String lobbyId);

  /// Opens a lobby with the student ready and the friend [friendId], called
  /// [friendName], invited (CF8 "Challenge").
  Future<BattleLobby> challenge({
    required String friendId,
    required String friendName,
  });
}
