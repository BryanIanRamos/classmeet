import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../data/models/people.dart';
import '../../../../data/models/work_feedback.dart';
import '../../application/work_feedback_providers.dart';
import 'delete_comment_sheet.dart';
import 'work_comment_tile.dart';
import 'work_like_button.dart';

/// The comments on shared work (D-43), under its page: "Comments (5)", a
/// field to write one ("Replying to Ara Dela Cruz" with a close button
/// while answering), then the comments newest first, each with its replies
/// oldest first. A name opens that person's profile (the student's own
/// opens PP1); Reply answers in the same thread; Delete asks first. A
/// failed action shows an alert that can be closed. Loading shows an
/// [AppLoader], a failed load an [ErrorState] that retries, and no comments
/// say so.
class WorkCommentsSection extends ConsumerStatefulWidget {
  const WorkCommentsSection({
    super.key,
    required this.code,
    required this.owner,
  });

  /// The work's link code.
  final String code;

  /// Who shared the work: their comments read "Creator".
  final PersonBrief owner;

  static const title = 'Comments';
  static const placeholder = 'Add a comment';
  static const replyPlaceholder = 'Write a reply';
  static const postLabel = 'Post';
  static const cancelReplyLabel = 'Stop replying';
  static const emptyText = 'No comments yet. Start the conversation.';

  static const fieldKey = ValueKey('work-comment-field');
  static const postKey = ValueKey('work-comment-post');
  static const cancelReplyKey = ValueKey('work-comment-cancel-reply');

  /// A comment can be at most this long.
  static const maxLength = 500;

  /// "Comments (5)"; just "Comments" with none.
  static String titleOf(int count) => count == 0 ? title : '$title ($count)';

  /// "Replying to Ara Dela Cruz".
  static String replyingToOf(WorkComment c) =>
      'Replying to ${WorkCommentTile.nameOf(c)}';

  /// The key of [commentId]'s like button.
  static Key likeKeyOf(String commentId) => ValueKey('comment-like-$commentId');

  @override
  ConsumerState<WorkCommentsSection> createState() =>
      _WorkCommentsSectionState();
}

class _WorkCommentsSectionState extends ConsumerState<WorkCommentsSection> {
  final _field = TextEditingController();
  final _focus = FocusNode();
  final _composerKey = GlobalKey();

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  WorkFeedbackController get _controller =>
      ref.read(workFeedbackControllerProvider(widget.code).notifier);

  Future<void> _post() async {
    if (await _controller.post(_field.text) && mounted) _field.clear();
  }

  void _reply(WorkComment comment) {
    _controller.replyTo(comment);
    _focus.requestFocus();
    if (_composerKey.currentContext case final composer?) {
      Scrollable.ensureVisible(
        composer,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    }
  }

  Future<void> _delete(WorkComment comment, {required bool hasReplies}) async {
    if (!await showDeleteCommentSheet(context, hasReplies: hasReplies)) return;
    await _controller.delete(comment);
  }

  void _openAuthor(PersonBrief author) =>
      context.push(author.isMe ? Routes.profile : Routes.person(author.id));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(workCommentsProvider(widget.code));
    final state = ref.watch(workFeedbackControllerProvider(widget.code));
    final now = ref.watch(clockProvider)();
    final comments = view.value;
    final replying = state.replyingTo;
    final posting = state.busy.contains(WorkFeedbackState.postAction);

    Widget tile(WorkComment c, {bool hasReplies = false}) => WorkCommentTile(
      key: ValueKey('comment-${c.id}'),
      comment: c,
      now: now,
      isCreator: c.author.id == widget.owner.id,
      likeButton: WorkLikeButton(
        key: WorkCommentsSection.likeKeyOf(c.id),
        likes: c.likes,
        liked: c.likedByMe,
        compact: true,
        onPressed: state.busy.contains(c.id)
            ? null
            : () => _controller.toggleCommentLike(c),
      ),
      onAuthor: () => _openAuthor(c.author),
      onReply: () => _reply(c),
      onDelete: c.canDelete && !state.busy.contains(c.id)
          ? () => _delete(c, hasReplies: hasReplies)
          : null,
    );

    final Widget list;
    if (comments != null) {
      final threads = workThreadsOf(comments);
      list = threads.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                WorkCommentsSection.emptyText,
                textAlign: TextAlign.center,
                style: AppTypography.b3.copyWith(color: colors.textSecondary),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final thread in threads) ...[
                  tile(thread.comment, hasReplies: thread.replies.isNotEmpty),
                  for (final reply in thread.replies) tile(reply),
                ],
              ],
            );
    } else if (view.hasError && !view.isLoading) {
      list = ErrorState(
        onRetry: () => ref.invalidate(workCommentsProvider(widget.code)),
      );
    } else {
      list = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(child: AppLoader()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: WorkCommentsSection.titleOf(comments?.length ?? 0),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (state.failure case final failure?) ...[
          AppAlert(
            title: failure,
            tone: AppAlertTone.error,
            onClose: _controller.dismissFailure,
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Column(
          key: _composerKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (replying != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      WorkCommentsSection.replyingToOf(replying),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.c1.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  AppButton.icon(
                    key: WorkCommentsSection.cancelReplyKey,
                    icon: AppIcons.x,
                    semanticLabel: WorkCommentsSection.cancelReplyLabel,
                    size: AppButtonSize.tiny,
                    style: AppButtonStyle.clear,
                    tone: AppButtonTone.neutral,
                    onPressed: _controller.cancelReply,
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    key: WorkCommentsSection.fieldKey,
                    controller: _field,
                    focusNode: _focus,
                    placeholder: replying == null
                        ? WorkCommentsSection.placeholder
                        : WorkCommentsSection.replyPlaceholder,
                    textInputAction: TextInputAction.send,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        WorkCommentsSection.maxLength,
                      ),
                    ],
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _post(),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppButton.icon(
                  key: WorkCommentsSection.postKey,
                  icon: AppIcons.sendHorizontal,
                  semanticLabel: WorkCommentsSection.postLabel,
                  onPressed: posting || _field.text.trim().isEmpty
                      ? null
                      : _post,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        list,
      ],
    );
  }
}
