import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/count_noun.dart';
import '../../../data/models/work_feedback.dart';
import '../../../data/providers.dart';

/// A shared work's likes and comments (D-43), by its link code: the rows
/// of a profile and the work's page.
final workReactionsProvider = FutureProvider.autoDispose
    .family<WorkReactions, String>(
      (ref, code) =>
          ref.watch(workFeedbackRepositoryProvider).fetchReactions(code),
    );

/// The comments and replies on a shared work, oldest first.
final workCommentsProvider = FutureProvider.autoDispose
    .family<List<WorkComment>, String>(
      (ref, code) =>
          ref.watch(workFeedbackRepositoryProvider).fetchComments(code),
    );

/// "12 likes · 3 comments".
String reactionsLineOf(WorkReactions r) =>
    '${countNoun(r.likes, 'like')} · ${countNoun(r.comments, 'comment')}';

/// What the work's page is doing (D-43): the comment being answered, the
/// actions under way, and the last one that failed.
final class WorkFeedbackState {
  const WorkFeedbackState({
    this.replyingTo,
    this.busy = const {},
    this.failure,
  });

  /// The comment the composer answers; null writes a new comment.
  final WorkComment? replyingTo;

  /// Ids of the actions under way: [likeAction], [postAction] or a comment
  /// id.
  final Set<String> busy;

  /// What didn't save, for an alert; null when nothing failed.
  final String? failure;

  static const likeAction = 'like';
  static const postAction = 'post';

  WorkFeedbackState copyWith({
    WorkComment? Function()? replyingTo,
    Set<String>? busy,
    String? Function()? failure,
  }) => WorkFeedbackState(
    replyingTo: replyingTo == null ? this.replyingTo : replyingTo(),
    busy: busy ?? this.busy,
    failure: failure == null ? this.failure : failure(),
  );
}

/// Likes and comments on one shared work, by link code (D-43). Each action
/// saves, then reloads the work's reactions and comments; one that fails
/// leaves them as they were and sets [WorkFeedbackState.failure].
class WorkFeedbackController extends Notifier<WorkFeedbackState> {
  WorkFeedbackController(this.code);

  final String code;

  static const likeFailed = "Your like didn't save.";
  static const postFailed = "Your comment didn't post.";
  static const commentLikeFailed = "That like didn't save.";
  static const deleteFailed = "The comment wasn't deleted.";

  @override
  WorkFeedbackState build() => const WorkFeedbackState();

  /// Answers [comment] with the composer.
  void replyTo(WorkComment comment) =>
      state = state.copyWith(replyingTo: () => comment, failure: () => null);

  /// Back to a new comment.
  void cancelReply() => state = state.copyWith(replyingTo: () => null);

  void dismissFailure() => state = state.copyWith(failure: () => null);

  /// Likes the work, or takes the like back.
  Future<void> toggleLike(WorkReactions current) => _run(
    WorkFeedbackState.likeAction,
    likeFailed,
    () => ref
        .read(workFeedbackRepositoryProvider)
        .setLiked(code, liked: !current.likedByMe),
  );

  /// Posts [body] (a reply when one is open) and says whether it went, so
  /// the composer can clear.
  Future<bool> post(String body) async {
    if (body.trim().isEmpty) return false;
    final replyTo = state.replyingTo;
    final ok = await _run(
      WorkFeedbackState.postAction,
      postFailed,
      () => ref
          .read(workFeedbackRepositoryProvider)
          .postComment(code, body, replyToId: replyTo?.id),
    );
    if (ok && ref.mounted) state = state.copyWith(replyingTo: () => null);
    return ok;
  }

  Future<void> toggleCommentLike(WorkComment comment) => _run(
    comment.id,
    commentLikeFailed,
    () => ref
        .read(workFeedbackRepositoryProvider)
        .setCommentLiked(comment.id, liked: !comment.likedByMe),
  );

  Future<void> delete(WorkComment comment) async {
    final ok = await _run(
      comment.id,
      deleteFailed,
      () => ref.read(workFeedbackRepositoryProvider).deleteComment(comment.id),
    );
    // A reply open on the deleted comment (or under it) goes with it.
    final open = state.replyingTo;
    if (ok &&
        ref.mounted &&
        open != null &&
        (open.id == comment.id || open.replyToId == comment.id)) {
      state = state.copyWith(replyingTo: () => null);
    }
  }

  Future<bool> _run(
    String action,
    String failure,
    Future<Object?> Function() call,
  ) async {
    if (state.busy.contains(action)) return false;
    final keepAlive = ref.keepAlive();
    state = state.copyWith(busy: {...state.busy, action}, failure: () => null);
    try {
      await call();
      if (!ref.mounted) return false;
      ref
        ..invalidate(workReactionsProvider(code))
        ..invalidate(workCommentsProvider(code));
      return true;
    } on Object {
      if (ref.mounted) state = state.copyWith(failure: () => failure);
      return false;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(busy: {...state.busy}..remove(action));
      }
      keepAlive.close();
    }
  }
}

final workFeedbackControllerProvider = NotifierProvider.autoDispose
    .family<WorkFeedbackController, WorkFeedbackState, String>(
      WorkFeedbackController.new,
    );
