import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/comment.dart';
import '../../application/discussion_controller.dart';
import 'question_comment_tile.dart';

/// The comments under the filter chips of the discussion sheet (frame 128): a
/// [QuestionCommentTile] for each, 12 apart, showing the whole text.
///
/// Until the list of the chosen chip is in ([DiscussionListStatus.loading]) it
/// is a loader; when it failed an [ErrorState] whose retry is [onRetry]; a list
/// with no comments says so, in words that fit the chip (provisional copy,
/// GAP-21).
class DiscussionList extends StatelessWidget {
  const DiscussionList({
    super.key,
    required this.status,
    required this.filter,
    required this.comments,
    required this.now,
    required this.isHelpfulOn,
    required this.onHelpful,
    required this.onReply,
    required this.onReport,
    required this.onRetry,
  });

  final DiscussionListStatus status;

  /// The chosen chip, for the words of an empty list.
  final CommentFilter filter;
  final List<Comment> comments;

  /// The time the ages are counted to.
  final DateTime now;

  /// Whether the Helpful button of a comment (by id) looks on.
  final bool Function(String commentId) isHelpfulOn;
  final ValueChanged<Comment> onHelpful;
  final VoidCallback onReply;
  final ValueChanged<Comment> onReport;
  final VoidCallback onRetry;

  /// Space between the tiles (spec 128, "Frame 1245": 12).
  static const gap = AppSpacing.sm;

  /// Space above and below the loader.
  static const loaderPadding = AppSpacing.xl;

  static const failedTitle = "Couldn't load the comments";

  /// The title and message of an empty list under [filter].
  static (String, String) emptyCopy(CommentFilter filter) => switch (filter) {
    CommentFilter.all => (
      'No comments yet',
      'Be the first to explain this one.',
    ),
    CommentFilter.mostHelpful => (
      'No helpful comments yet',
      'Comments that classmates find helpful show up here.',
    ),
    CommentFilter.fromCreator => (
      'Nothing from the creator yet',
      'The creator of this quiz has not commented on this question.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case DiscussionListStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: loaderPadding),
          child: Center(child: AppLoader()),
        );
      case DiscussionListStatus.failed:
        return ErrorState(title: failedTitle, onRetry: onRetry);
      case DiscussionListStatus.ready:
        if (comments.isEmpty) {
          final (title, message) = emptyCopy(filter);
          return EmptyState(title: title, message: message);
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < comments.length; i++) ...[
              if (i > 0) const SizedBox(height: gap),
              QuestionCommentTile(
                key: ValueKey('discussion-comment-${comments[i].id}'),
                comment: comments[i],
                now: now,
                maxBodyLines: null,
                helpfulMarked: isHelpfulOn(comments[i].id),
                onHelpful: () => onHelpful(comments[i]),
                onReply: onReply,
                onReport: () => onReport(comments[i]),
              ),
            ],
          ],
        );
    }
  }
}
