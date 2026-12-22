import '../models/work_feedback.dart';

/// Likes and comments on shared work (D-43), by the work's link code.
/// Anyone who can open the work can like it and comment. A code that is
/// unknown or private throws a `RepositoryException`, as does an unknown
/// comment id.
abstract interface class WorkFeedbackRepository {
  /// The likes and comments of the work with [code].
  Future<WorkReactions> fetchReactions(String code);

  /// Likes or unlikes the work and returns its reactions after it. Throws
  /// for the student's own work.
  Future<WorkReactions> setLiked(String code, {required bool liked});

  /// The comments and replies on the work, oldest first
  /// ([workThreadsOf] orders them for the page).
  Future<List<WorkComment>> fetchComments(String code);

  /// Posts the student's comment, or a reply to [replyToId]; a reply to a
  /// reply answers the comment it is under, so threads stay one level deep.
  /// Throws for an empty [body].
  Future<WorkComment> postComment(
    String code,
    String body, {
    String? replyToId,
  });

  /// Likes or unlikes a comment and returns it after.
  Future<WorkComment> setCommentLiked(String commentId, {required bool liked});

  /// Deletes a comment the student wrote, or any comment on the student's
  /// own work, with its replies. Throws for anyone else's comment.
  Future<void> deleteComment(String commentId);
}
