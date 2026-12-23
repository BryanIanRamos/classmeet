import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/friends.dart';
import '../../../data/providers.dart';

/// Every friend, those studying now first (CF8).
final friendsProvider = FutureProvider.autoDispose<List<Friend>>(
  (ref) => ref.watch(friendsRepositoryProvider).fetchFriends(),
);

/// Friend requests waiting for an answer (CF8, the requests page).
final friendRequestsProvider = FutureProvider.autoDispose<List<FriendRequest>>(
  (ref) => ref.watch(friendsRepositoryProvider).fetchRequests(),
);

/// CF9 "From your class (ITE 13)".
final friendSuggestionsProvider = FutureProvider.autoDispose<FriendSuggestions>(
  (ref) => ref.watch(friendsRepositoryProvider).fetchSuggestions(),
);

/// Students matching a username search (CF9); empty for a blank query.
final peopleSearchProvider = FutureProvider.autoDispose
    .family<List<PersonSuggestion>, String>(
      (ref, query) => ref.watch(friendsRepositoryProvider).searchPeople(query),
    );

/// The student's friend code (CF9 "Your code: @bryan").
final friendCodeProvider = FutureProvider.autoDispose<String>(
  (ref) => ref.watch(friendsRepositoryProvider).fetchFriendCode(),
);

/// "Allow friend requests from anyone" (CF9).
final openRequestsProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(friendsRepositoryProvider).fetchOpenRequests(),
);

/// The line under a friend's name: "Reviewing ITE 13 · 12-day streak".
String friendLineOf(Friend friend) => [
  if (friend.activity.isNotEmpty) friend.activity,
  if (friend.streakDays > 0) '${friend.streakDays}-day streak',
].join(' · ');

/// [friends] whose name contains [query] (any case); all for a blank one.
List<Friend> friendsMatching(List<Friend> friends, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return friends;
  return [
    for (final f in friends)
      if (f.name.toLowerCase().contains(q)) f,
  ];
}
