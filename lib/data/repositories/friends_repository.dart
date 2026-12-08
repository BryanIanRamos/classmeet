import '../models/friends.dart';

/// The student's friends (v2 CF8–CF9): who is studying now, friend
/// requests, classmates to add, username search, the friend code and who
/// may send requests. Calls on an unknown id throw a `RepositoryException`.
abstract interface class FriendsRepository {
  /// Every friend: those studying now first (CF8 "Studying now"), then the
  /// others.
  Future<List<Friend>> fetchFriends();

  /// Requests waiting for an answer (CF8 "Friend requests (2)"), newest
  /// first.
  Future<List<FriendRequest>> fetchRequests();

  /// Accepts or declines [requestId]. Accepting returns the new friend;
  /// declining returns null.
  Future<Friend?> answerRequest(String requestId, {required bool accept});

  /// Cheers a friend's finish (CF8 "Cheer"); a second cheer changes nothing.
  Future<Friend> cheer(String friendId);

  /// Classmates who are not friends yet (CF9 "From your class (ITE 13)").
  Future<FriendSuggestions> fetchSuggestions();

  /// Students whose username or name contains [query] (CF9 "Search by
  /// username"), friends left out; empty for a blank query.
  Future<List<PersonSuggestion>> searchPeople(String query);

  /// Sends a friend request to [personId] ("Add" → "Requested"; sticky).
  Future<PersonSuggestion> sendRequest(String personId);

  /// The student found by a scanned or typed friend code ("@kim.n"). Throws
  /// for an unknown code.
  Future<PersonSuggestion> findByCode(String code);

  /// The student's own friend code (CF9 "Your code: @bryan").
  Future<String> fetchFriendCode();

  /// "Allow friend requests from anyone" (off by default, CF9).
  Future<bool> fetchOpenRequests();

  /// Saves "Allow friend requests from anyone" and returns it.
  Future<bool> setOpenRequests({required bool open});
}
