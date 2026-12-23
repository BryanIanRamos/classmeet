import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/count_noun.dart';
import '../../../data/models/people.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';

/// Someone's public profile (D-35), by id. Following or unfollowing
/// reloads it, so its counts stay right.
final personProvider = FutureProvider.autoDispose.family<PublicProfile, String>(
  (ref, personId) => ref.watch(peopleRepositoryProvider).fetchPerson(personId),
);

/// Who follows a person, by id.
final followersProvider = FutureProvider.autoDispose
    .family<List<PersonBrief>, String>(
      (ref, personId) =>
          ref.watch(peopleRepositoryProvider).fetchFollowers(personId),
    );

/// Whom a person follows, by id.
final followingListProvider = FutureProvider.autoDispose
    .family<List<PersonBrief>, String>(
      (ref, personId) =>
          ref.watch(peopleRepositoryProvider).fetchFollowing(personId),
    );

/// A follow or unfollow that didn't save: the pages that show Follow show
/// an alert for it until it is closed or another follow is tried.
typedef FollowFailure = ({String personId, String name, bool follow});

/// The last [FollowFailure], or null.
final followFailureProvider =
    NotifierProvider<FollowFailureNotifier, FollowFailure?>(
      FollowFailureNotifier.new,
    );

class FollowFailureNotifier extends Notifier<FollowFailure?> {
  @override
  FollowFailure? build() => null;

  void report(FollowFailure failure) => state = failure;

  void clear() => state = null;
}

/// The ids of everyone the student follows. Follow buttons everywhere
/// read it, so a follow on one page shows on every other.
final followingProvider =
    AsyncNotifierProvider<FollowingController, Set<String>>(
      FollowingController.new,
    );

class FollowingController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() =>
      ref.watch(peopleRepositoryProvider).fetchFollowingIds();

  /// Follows or unfollows [person] at once, then saves. A failed save flips
  /// the button back and reports a [FollowFailure]; a saved one reloads the
  /// profiles and follow lists, so their counts follow.
  Future<void> setFollowing(PersonBrief person, {required bool follow}) async {
    final before = state.value;
    if (before == null || person.isMe) return;
    ref.read(followFailureProvider.notifier).clear();
    state = AsyncData({
      for (final id in before)
        if (id != person.id) id,
      if (follow) person.id,
    });
    try {
      final after = await ref
          .read(peopleRepositoryProvider)
          .setFollowing(person.id, follow: follow);
      if (!ref.mounted) return;
      state = AsyncData(after);
      ref
        ..invalidate(personProvider)
        ..invalidate(followersProvider)
        ..invalidate(followingListProvider);
    } on RepositoryException {
      if (!ref.mounted) return;
      state = AsyncData(before);
      ref.read(followFailureProvider.notifier).report((
        personId: person.id,
        name: person.name,
        follow: follow,
      ));
    }
  }
}

/// "@ara.m · BSCS 3A · CSU": the line under a person's name.
String personLineOf(PersonBrief person) =>
    [person.handle, if (person.caption.isNotEmpty) person.caption].join(' · ');

/// "7 followers", "1 follower".
String followersLabelOf(int count) => countNoun(count, 'follower');

/// "3 following".
String followingLabelOf(int count) => '$count following';
