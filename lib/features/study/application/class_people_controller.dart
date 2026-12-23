import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/classroom.dart';
import '../../../data/providers.dart';

/// The People tab of the class [classId] (CF6): the teacher, the classmates
/// listed and how many there are.
final classRosterProvider = FutureProvider.autoDispose
    .family<ClassRoster, String>(
      (ref, classId) =>
          ref.watch(classroomRepositoryProvider).fetchRoster(classId),
    );

/// Friend requests sent from a class's People tab: the friendship each
/// request came back with, the requests on their way, and whether the last
/// one failed.
final class FriendRequestsState {
  const FriendRequestsState({
    this.sent = const {},
    this.sending = const {},
    this.failed = false,
  });

  /// By member id.
  final Map<String, Friendship> sent;

  /// Member ids whose request is on its way ("Add friend" waits).
  final Set<String> sending;
  final bool failed;

  /// [member] as the tab shows it: with the friendship a request returned.
  Friendship friendshipOf(ClassMember member) =>
      sent[member.id] ?? member.friendship;
}

/// "Add friend" on CF6 for one class: [request] sends a friend request and
/// keeps what it returned ("Requested"), or marks the failure. Requests
/// stick in the repository, so the roster reads them back after a reload.
class FriendRequestsController extends Notifier<FriendRequestsState> {
  FriendRequestsController(this.classId);

  final String classId;

  @override
  FriendRequestsState build() => const FriendRequestsState();

  Future<void> request(String memberId) async {
    if (state.sending.contains(memberId)) return;
    final keepAlive = ref.keepAlive();
    state = FriendRequestsState(
      sent: state.sent,
      sending: {...state.sending, memberId},
    );
    try {
      final member = await ref
          .read(classroomRepositoryProvider)
          .requestFriend(classId, memberId);
      if (!ref.mounted) return;
      state = FriendRequestsState(
        sent: {...state.sent, memberId: member.friendship},
        sending: {...state.sending}..remove(memberId),
      );
    } on Object {
      if (ref.mounted) {
        state = FriendRequestsState(
          sent: state.sent,
          sending: {...state.sending}..remove(memberId),
          failed: true,
        );
      }
    } finally {
      keepAlive.close();
    }
  }

  /// Hides the failure notice.
  void dismissFailure() =>
      state = FriendRequestsState(sent: state.sent, sending: state.sending);
}

final friendRequestsControllerProvider = NotifierProvider.autoDispose
    .family<FriendRequestsController, FriendRequestsState, String>(
      FriendRequestsController.new,
    );
