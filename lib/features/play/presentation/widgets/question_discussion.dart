import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/clock.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/comment.dart';
import '../../application/discussion_controller.dart';
import '../../application/play_providers.dart';
import 'question_comment_tile.dart';

/// "Class discussion (13)" with "View all", and the first two comments
/// (frame 126, "Frame 1287"): a 48-tall header row (B2 title, B3 Sage link, 12
/// above and below), then the tiles 10 apart. The comments come from
/// [questionCommentsProvider].
///
/// "View all" and "Add a comment" call [onOpen], which opens the discussion
/// sheet (128); Reply calls [onReply] (the sheet with the composer focused: no
/// reply thread is designed, GAP-40); Report calls [onReport] with the comment.
/// Helpful marks the comment right here ([helpfulMarksProvider]): its pill
/// turns Talon at once, the count follows the repository's answer, and a
/// failed mark says so under the header (the pill tries again).
///
/// The section waits (nothing shows) while the comments load; with none it
/// says so and offers "Add a comment" in place of "View all"; when they cannot
/// be loaded it says so and offers to try again (provisional copy, GAP-21).
class QuestionDiscussion extends ConsumerWidget {
  const QuestionDiscussion({
    super.key,
    required this.questionId,
    required this.onOpen,
    required this.onReply,
    required this.onReport,
  });

  final String questionId;

  /// View all and "Add a comment".
  final VoidCallback onOpen;

  /// Reply on a comment.
  final VoidCallback onReply;

  /// Report on a comment.
  final ValueChanged<Comment> onReport;

  /// What the note says after a Helpful mark failed.
  static const markFailedNote =
      "Couldn't mark that comment helpful. Tap Helpful to try again.";

  /// Tiles shown before "View all".
  static const previewCount = 2;

  /// Vertical padding of the header row, and the gap under it and between
  /// tiles (spec 126: 12 and 10).
  static const headerPadding = AppSpacing.sm;
  static const gap = 10.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = questionCommentsProvider(questionId);
    final comments = ref.watch(provider);
    if (comments.hasError && !comments.isLoading) {
      return _Header(
        title: 'Class discussion',
        linkLabel: 'Try again',
        onLink: () => ref.invalidate(provider),
        note: "Couldn't load the class discussion.",
      );
    }
    final list = comments.value;
    if (list == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final marks = ref.watch(helpfulMarksProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          title: 'Class discussion (${list.length})',
          linkLabel: list.isEmpty ? 'Add a comment' : 'View all',
          onLink: onOpen,
          note: list.isEmpty
              ? 'No comments yet. Be the first to explain this one.'
              : marks.failedIn(questionId) != null
              ? markFailedNote
              : null,
        ),
        for (final comment in list.take(previewCount)) ...[
          const SizedBox(height: gap),
          QuestionCommentTile(
            key: ValueKey('comment-${comment.id}'),
            comment: comment,
            now: now,
            helpfulMarked: marks.isOn(comment.id),
            onHelpful: () => unawaited(
              ref
                  .read(helpfulMarksProvider.notifier)
                  .mark(comment, questionId: questionId),
            ),
            onReply: onReply,
            onReport: () => onReport(comment),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.linkLabel,
    required this.onLink,
    this.note,
  });

  final String title;
  final String linkLabel;
  final VoidCallback onLink;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final note = this.note;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: QuestionDiscussion.headerPadding,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTypography.b2.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
              const SizedBox(width: QuestionDiscussion.gap),
              Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onLink,
                  child: Text(
                    linkLabel,
                    maxLines: 1,
                    style: AppTypography.b3.copyWith(
                      color: colors.textSecondaryAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (note != null)
          Text(
            note,
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
      ],
    );
  }
}
