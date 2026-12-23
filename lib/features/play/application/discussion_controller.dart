import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/comment.dart';
import '../../../data/providers.dart';
import 'play_providers.dart';

/// Where the list under the filter chips stands.
enum DiscussionListStatus { loading, ready, failed }

/// What the discussion sheet (128) shows once it has opened: the chosen chip,
/// the list under it, and where a post stands.
final class DiscussionData {
  const DiscussionData({
    this.filter = CommentFilter.all,
    this.comments = const [],
    this.listStatus = DiscussionListStatus.ready,
    this.total,
    this.posting = false,
    this.postFailed = false,
  });

  /// The chosen chip.
  final CommentFilter filter;

  /// The comments under [filter], as the repository lists them, once
  /// [listStatus] is [DiscussionListStatus.ready].
  final List<Comment> comments;

  /// Whether [comments] belong to [filter] ([DiscussionListStatus.ready]), are
  /// on their way, or failed to load.
  final DiscussionListStatus listStatus;

  /// The comments in the whole discussion, as the last load of All counted
  /// them (and a comment posted since): the "13 comments" under the title
  /// (INC-37). Null until All has loaded.
  final int? total;

  /// A comment is being posted: the send button waits.
  final bool posting;

  /// The last post failed. The text is still in the field.
  final bool postFailed;

  DiscussionData copyWith({
    CommentFilter? filter,
    List<Comment>? comments,
    DiscussionListStatus? listStatus,
    int? total,
    bool? posting,
    bool? postFailed,
  }) => DiscussionData(
    filter: filter ?? this.filter,
    comments: comments ?? this.comments,
    listStatus: listStatus ?? this.listStatus,
    total: total ?? this.total,
    posting: posting ?? this.posting,
    postFailed: postFailed ?? this.postFailed,
  );
}

/// Drives the discussion sheet (128) of the question [questionId]: the filter
/// chips with the list under the chosen one, and the composer.
///
/// The first load fetches All. After it the sheet always has data: choosing a
/// chip ([selectFilter]) shows it at once and loads its list under it (the old
/// list goes), and if that fails the list alone shows an error whose retry is
/// [retryList], so the chips stay and another one can be chosen. Chips do
/// nothing before the first load has answered. A failed first load is the same
/// error under the chips.
///
/// Only the newest request counts: a slower, older answer (two chips tapped
/// quickly), and any answer after the sheet was left, are dropped
/// (`ref.mounted`).
///
/// [post] trims the text, ignores an empty one, and sends one comment at a
/// time ([DiscussionData.posting]). A failure sets [DiscussionData.postFailed]
/// and changes nothing else, so the same call tries again with the text still
/// in the field. A posted comment belongs to All: it goes on top of that list
/// (and All is chosen if another chip was). The provider stays alive while a
/// post runs, so it still lands, and the preview under the question still
/// learns of it, if the sheet is closed meanwhile.
///
/// [markHelpful] marks through [helpfulMarksProvider], which the preview under
/// the question uses too, and puts the repository's answer (the comment with
/// its new count) in the list.
///
/// After a post or a mark the preview's [questionCommentsProvider] is
/// invalidated, so it shows the change by the time the sheet closes.
class DiscussionController extends AsyncNotifier<DiscussionData> {
  DiscussionController(this.questionId);

  final String questionId;

  /// Counts the list requests; a request is current while its number is the
  /// last.
  int _request = 0;

  @override
  Future<DiscussionData> build() async {
    ++_request;
    final comments = await _fetch(CommentFilter.all);
    if (comments == null) {
      return const DiscussionData(listStatus: DiscussionListStatus.failed);
    }
    return DiscussionData(comments: comments, total: comments.length);
  }

  /// The list of [filter], or null when it could not be loaded.
  Future<List<Comment>?> _fetch(CommentFilter filter) async {
    try {
      return await ref
          .read(commentRepositoryProvider)
          .fetchComments(questionId, filter: filter);
    } on Object {
      return null;
    }
  }

  /// Loads the list of [filter] into the state, if [request] is still the
  /// current one. A [first] comment goes on top (a comment just posted).
  Future<void> _load(
    CommentFilter filter,
    int request, {
    Comment? first,
  }) async {
    final fetched = await _fetch(filter);
    // Left meanwhile, or another list was asked for: the answer is not wanted.
    if (!ref.mounted || request != _request) return;
    final current = state.value;
    if (current == null) return;
    if (fetched == null) {
      state = AsyncData(
        current.copyWith(listStatus: DiscussionListStatus.failed),
      );
      return;
    }
    final comments = first == null
        ? fetched
        : [first, ...fetched.where((c) => c.id != first.id)];
    state = AsyncData(
      current.copyWith(
        comments: comments,
        listStatus: DiscussionListStatus.ready,
        total: filter == CommentFilter.all ? comments.length : null,
      ),
    );
  }

  /// Chooses the chip of [filter] and loads its list. A tap on the chosen chip
  /// does nothing, unless its list failed to load.
  Future<void> selectFilter(CommentFilter filter) async {
    final data = state.value;
    if (data == null) return;
    if (filter == data.filter &&
        data.listStatus != DiscussionListStatus.failed) {
      return;
    }
    final request = ++_request;
    state = AsyncData(
      data.copyWith(filter: filter, listStatus: DiscussionListStatus.loading),
    );
    await _load(filter, request);
  }

  /// Loads the list of the chosen chip again (the list's "Try again").
  Future<void> retryList() {
    final data = state.value;
    if (data == null) {
      ref.invalidateSelf();
      return Future<void>.value();
    }
    return selectFilter(data.filter);
  }

  /// Posts [text] as a new comment; true once it is posted. Ignored (false)
  /// when it is empty, when another post is running and before the sheet has
  /// loaded.
  Future<bool> post(String text) async {
    final body = text.trim();
    final data = state.value;
    if (body.isEmpty || data == null || data.posting) return false;
    state = AsyncData(data.copyWith(posting: true, postFailed: false));
    final link = ref.keepAlive();
    try {
      Comment? sent;
      try {
        sent = await ref
            .read(commentRepositoryProvider)
            .postComment(questionId, body);
      } on Object {
        sent = null;
      }
      if (!ref.mounted) return sent != null;
      final current = state.value;
      if (current == null) return sent != null;
      final posted = sent;
      if (posted == null) {
        state = AsyncData(current.copyWith(posting: false, postFailed: true));
        return false;
      }
      ref.invalidate(questionCommentsProvider(questionId));
      if (current.filter == CommentFilter.all &&
          current.listStatus == DiscussionListStatus.ready) {
        final comments = [
          posted,
          ...current.comments.where((c) => c.id != posted.id),
        ];
        state = AsyncData(
          current.copyWith(
            posting: false,
            postFailed: false,
            comments: comments,
            total: comments.length,
          ),
        );
        return true;
      }
      // Another list, or none yet: a posted comment belongs to All, so All is
      // chosen, and loaded again with the comment on top.
      final request = ++_request;
      final total = current.total;
      state = AsyncData(
        current.copyWith(
          posting: false,
          postFailed: false,
          filter: CommentFilter.all,
          comments: [posted],
          listStatus: DiscussionListStatus.loading,
          total: total == null ? null : total + 1,
        ),
      );
      unawaited(_load(CommentFilter.all, request, first: posted));
      return true;
    } finally {
      link.close();
    }
  }

  /// Marks [comment] helpful; see [HelpfulMarksController.mark]. The comment
  /// the repository answers with replaces it in the list.
  Future<void> markHelpful(Comment comment) async {
    final marks = ref.read(helpfulMarksProvider.notifier);
    final updated = await marks.mark(comment, questionId: questionId);
    if (updated == null || !ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        comments: [
          for (final c in current.comments) c.id == updated.id ? updated : c,
        ],
      ),
    );
  }
}

final discussionControllerProvider = AsyncNotifierProvider.autoDispose
    .family<DiscussionController, DiscussionData, String>(
      DiscussionController.new,
    );

/// The comments the student marked helpful, and the marks on their way, for
/// the Helpful buttons of the preview under the question (126) and of the
/// discussion sheet (128).
final class HelpfulMarks {
  const HelpfulMarks({
    this.marked = const {},
    this.pending = const {},
    this.failed,
    this.failedQuestionId,
  });

  /// The comments marked, by id. A comment is marked once (the repository
  /// counts one mark per student), so these are not marked again.
  final Set<String> marked;

  /// The comments whose mark is being sent.
  final Set<String> pending;

  /// The comment whose last mark failed, and the question it is under.
  final Comment? failed;
  final String? failedQuestionId;

  /// Whether the Helpful button of [commentId] looks on: the mark was sent
  /// (it looks on as soon as it is tapped, the count follows the answer).
  bool isOn(String commentId) =>
      marked.contains(commentId) || pending.contains(commentId);

  /// The comment of [questionId] whose last mark failed, if any.
  Comment? failedIn(String questionId) =>
      failedQuestionId == questionId ? failed : null;
}

/// Marks comments helpful.
///
/// Busy, then update (not optimistic with a rollback): the count is the
/// repository's, not a guess. [mark] waits for the answer (the comment with its
/// new count) and only then do the lists change, so a failure never leaves a
/// wrong count, and nothing has to be rolled back. The button itself looks on
/// at once ([HelpfulMarks.isOn]) so the tap shows, and goes back to normal if
/// the mark fails, with the comment in [HelpfulMarks.failed] for a notice whose
/// retry marks it again. A comment already marked, or being marked, is not sent
/// again.
///
/// It lives as long as the app, so the Helpful buttons of the preview (no
/// sheet open) and of the sheet agree, and a mark is still counted if the sheet
/// is closed while it runs. What the student marked is known for this session
/// only: [Comment] has no "marked by me" flag (GAP-41).
class HelpfulMarksController extends Notifier<HelpfulMarks> {
  @override
  HelpfulMarks build() => const HelpfulMarks();

  /// Marks [comment] of [questionId] helpful and returns it with its new
  /// count, or null when it was not marked: a failure, or a comment that was
  /// marked or is being marked already. A mark invalidates the preview of
  /// [questionId], so it shows the new count.
  Future<Comment?> mark(Comment comment, {required String questionId}) async {
    final id = comment.id;
    if (state.isOn(id)) return null;
    // A new mark clears the last failure.
    state = HelpfulMarks(marked: state.marked, pending: {...state.pending, id});
    Comment? updated;
    try {
      updated = await ref.read(commentRepositoryProvider).markHelpful(id);
    } on Object {
      updated = null;
    }
    if (!ref.mounted) return null;
    final pending = {...state.pending}..remove(id);
    if (updated == null) {
      state = HelpfulMarks(
        marked: state.marked,
        pending: pending,
        failed: comment,
        failedQuestionId: questionId,
      );
      return null;
    }
    state = HelpfulMarks(marked: {...state.marked, id}, pending: pending);
    ref.invalidate(questionCommentsProvider(questionId));
    return updated;
  }

  /// Hides the notice of the last failed mark.
  void dismissFailure() {
    if (state.failed == null) return;
    state = HelpfulMarks(marked: state.marked, pending: state.pending);
  }
}

final helpfulMarksProvider =
    NotifierProvider<HelpfulMarksController, HelpfulMarks>(
      HelpfulMarksController.new,
    );
