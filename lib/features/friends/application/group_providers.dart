import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/count_noun.dart';
import '../../../core/format/dates.dart';
import '../../../data/models/groups.dart';
import '../../../data/providers.dart';

/// The student's groups (CF11 "Your groups"), newest activity first.
final groupsProvider = FutureProvider.autoDispose<List<StudyGroup>>(
  (ref) => ref.watch(groupRepositoryProvider).fetchGroups(),
);

/// A group's room (CF12): topic split, threads, files and battles.
final groupRoomProvider = FutureProvider.autoDispose.family<GroupRoom, String>(
  (ref, groupId) => ref.watch(groupRepositoryProvider).fetchRoom(groupId),
);

/// A thread's messages, oldest first.
final threadMessagesProvider = FutureProvider.autoDispose
    .family<List<GroupMessage>, ({String groupId, String threadId})>(
      (ref, ids) => ref
          .watch(groupRepositoryProvider)
          .fetchMessages(ids.groupId, ids.threadId),
    );

/// A group row's line: "5 members · 2 new threads", "8 members · battle
/// tonight", "4 members".
String groupLineOf(StudyGroup group) => [
  countNoun(group.memberCount, 'member'),
  if (group.newThreads > 0) countNoun(group.newThreads, 'new thread'),
  ?group.note,
].join(' · ');

/// How long ago, as CF12 writes it: "now", "5m", "1h", "1d", "2w".
String shortAgoOf(DateTime at, DateTime now) {
  final since = now.difference(at);
  if (since.inMinutes < 1) return 'now';
  if (since.inHours < 1) return '${since.inMinutes}m';
  if (since.inDays < 1) return '${since.inHours}h';
  if (since.inDays < 7) return '${since.inDays}d';
  return '${since.inDays ~/ 7}w';
}

/// A thread row's line: "Eya · 3 replies · 1h".
String threadLineOf(GroupThread thread, DateTime now) => [
  thread.author,
  countNoun(thread.replies, 'reply', 'replies'),
  shortAgoOf(thread.lastActivity, now),
].join(' · ');

/// A file row's line: "Ara · 4h".
String fileLineOf(GroupFile file, DateTime now) =>
    '${file.sharedBy} · ${shortAgoOf(file.sharedAt, now)}';

/// A battle row's line: "Today · 8:00 PM", "Tomorrow · 8:00 PM" or
/// "Fri, Nov 28 · 8:00 PM".
String battleLineOf(GroupBattle battle, DateTime now) {
  final day = switch (daysUntil(battle.startsAt, now)) {
    0 => 'Today',
    1 => 'Tomorrow',
    _ => weekdayMonthDay(battle.startsAt),
  };
  return '$day · ${clockTime(battle.startsAt)}';
}
