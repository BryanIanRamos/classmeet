import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/count_noun.dart';
import '../../../data/models/sharing.dart';
import '../../../data/providers.dart';

/// What friends and classes shared with the student (CF10), newest first.
final sharedWithMeProvider = FutureProvider.autoDispose<List<SharedItem>>(
  (ref) => ref.watch(sharingRepositoryProvider).fetchSharedWithMe(),
);

/// How the student's quiz (CF14) or reviewer (D-35) is shared, by its id.
/// Fails for one the student didn't make, so the share action only shows
/// once this has a value.
final shareSettingsProvider = FutureProvider.autoDispose
    .family<ShareSettings, String>(
      (ref, itemId) =>
          ref.watch(sharingRepositoryProvider).fetchShareSettings(itemId),
    );

/// What a shared quiz or reviewer link shows (CF15, D-35), by its code.
final linkPreviewProvider = FutureProvider.autoDispose
    .family<SharedLinkPreview, String>(
      (ref, code) =>
          ref.watch(sharingRepositoryProvider).fetchLinkPreview(code),
    );

/// How the student's quiz is doing (CF16).
final creatorStatsProvider = FutureProvider.autoDispose
    .family<CreatorStats, String>(
      (ref, quizId) =>
          ref.watch(sharingRepositoryProvider).fetchCreatorStats(quizId),
    );

/// A shared row's title: a challenge reads "Challenge: beat 18/20".
String sharedTitleOf(SharedItem item) => switch (item.challenge) {
  final c? => 'Challenge: beat ${c.correct}/${c.total}',
  null => item.title,
};

/// "2 days left", "1 day left", "Ends today" or "Ended", by calendar day.
String timeLeftOf(DateTime endsAt, DateTime now) {
  if (!endsAt.isAfter(now)) return 'Ended';
  final days = DateUtils.dateOnly(
    endsAt,
  ).difference(DateUtils.dateOnly(now)).inDays;
  return days < 1 ? 'Ends today' : '${countNoun(days, 'day')} left';
}

/// A shared row's line: "From Joshua · ITE 13 Week 3 · 2 days left",
/// "Quiz from Ara · 40 items", "Reviewer from ITE 13 class" or
/// "Flashcards from Eya · can copy".
String sharedLineOf(SharedItem item, DateTime now) {
  if (item.challenge case final c?) {
    return [
      'From ${item.from}',
      ?item.detail,
      timeLeftOf(c.endsAt, now),
    ].join(' · ');
  }
  final from = item.fromClass ? '${item.from} class' : item.from;
  final String? extra = switch (item.itemCount) {
    final n? => countNoun(n, 'item'),
    null when item.fromClass => null,
    null => item.access.note,
  };
  return ['${item.kind.label} from $from', ?extra].join(' · ');
}

/// [items] of [kind]; all of them for null.
List<SharedItem> sharedOfKind(List<SharedItem> items, SharedKind? kind) =>
    kind == null ? items : [...items.where((i) => i.kind == kind)];

/// CF14's card line: "ITE13 · 20 items · by Bryan" for a quiz, "CSC126 ·
/// 8 pages · by Bryan" for a reviewer.
String shareCaptionOf(ShareSettings s) {
  final unit = s.kind == SharedKind.quiz ? 'item' : s.kind.unit;
  return [
    if (s.classCode.isNotEmpty) s.classCode,
    countNoun(s.itemCount, unit),
    'by ${s.author}',
  ].join(' · ');
}

/// The message "Messenger" copies: the quiz with the score to beat when
/// challenge mode is on, or the reviewer, and the link.
String shareMessageOf(ShareSettings s) {
  if (s.kind != SharedKind.quiz) {
    return 'Read my ${s.kind.label.toLowerCase()} "${s.title}" on '
        'ClassMeet. ${s.link}';
  }
  final best = s.bestCorrect;
  final challenge = s.challengeMode && best != null
      ? ' Can you beat my $best/${s.itemCount}?'
      : '';
  return 'Try my quiz "${s.title}" on ClassMeet.$challenge ${s.link}';
}
