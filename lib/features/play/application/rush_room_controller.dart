import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/rush_room.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/rush_room_repository.dart';

/// The Semester Rush room [code] as it changes (D-36).
final rushRoomProvider = StreamProvider.autoDispose.family<RushRoom, String>(
  (ref, code) => ref.watch(rushRoomRepositoryProvider).watchRoom(code),
);

/// Rooms the student is invited to (the Play hub's rooms section).
final rushInvitesProvider = FutureProvider.autoDispose<List<RushInvite>>(
  (ref) => ref.watch(rushRoomRepositoryProvider).fetchInvites(),
);

/// A room code as typed or scanned: the code in a link, in capitals,
/// without spaces or dashes ("qz7-m4" → "QZ7M4").
String rushCodeOf(String text) {
  final trimmed = text.trim();
  final link = Uri.tryParse(trimmed);
  final raw = link != null && link.hasScheme && link.pathSegments.isNotEmpty
      ? link.pathSegments.last
      : trimmed;
  return raw.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
}

/// The room calls the page makes.
enum RushRoomAction {
  join,
  invite,
  addComputer,
  remove,
  length,
  ready,
  start,
  leave,
}

/// The call in flight, if any, and the last one that failed.
final class RushRoomActions {
  const RushRoomActions({this.busy, this.failed});

  final RushRoomAction? busy;
  final RushRoomAction? failed;
}

/// The host's and a guest's calls on the room [code] (D-36). A failure
/// shows until the next call; the room itself comes from
/// [rushRoomProvider], so a call needs no reload.
class RushRoomController extends Notifier<RushRoomActions> {
  RushRoomController(this.code);

  final String code;

  @override
  RushRoomActions build() => const RushRoomActions();

  Future<bool> _run(
    RushRoomAction action,
    Future<Object?> Function() call,
  ) async {
    state = RushRoomActions(busy: action);
    try {
      await call();
      if (ref.mounted) state = const RushRoomActions();
      return true;
    } on RepositoryException {
      if (ref.mounted) state = RushRoomActions(failed: action);
      return false;
    }
  }

  RushRoomRepository get _rooms => ref.read(rushRoomRepositoryProvider);

  /// Takes a seat in the room (not ready yet).
  Future<bool> join() => _run(RushRoomAction.join, () => _rooms.joinRoom(code));

  Future<bool> invite(String personId) =>
      _run(RushRoomAction.invite, () => _rooms.invite(code, personId));

  Future<bool> addComputer(RushLevel level) =>
      _run(RushRoomAction.addComputer, () => _rooms.addComputer(code, level));

  Future<bool> remove(String seatId) =>
      _run(RushRoomAction.remove, () => _rooms.removeSeat(code, seatId));

  Future<bool> setLength(RushLength length) =>
      _run(RushRoomAction.length, () => _rooms.setLength(code, length));

  Future<bool> setReady({required bool ready}) =>
      _run(RushRoomAction.ready, () => _rooms.setReady(code, ready: ready));

  /// Host: starts the match; the page follows the room into it.
  Future<bool> start() {
    if (state.busy == RushRoomAction.start) return Future.value(false);
    return _run(RushRoomAction.start, () => _rooms.start(code));
  }

  Future<bool> leave() => _run(RushRoomAction.leave, () => _rooms.leave(code));
}

final rushRoomControllerProvider = NotifierProvider.autoDispose
    .family<RushRoomController, RushRoomActions, String>(
      RushRoomController.new,
    );
