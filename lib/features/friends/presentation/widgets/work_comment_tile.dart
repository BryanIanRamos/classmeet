import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../data/models/work_feedback.dart';
import '../../../play/presentation/widgets/question_comment_tile.dart'
    show commentAgeLabel;

/// A comment on shared work, or a reply under one (D-43): a 32 Sage-100
/// circle with the person glyph, the name (B3 bold, a button that opens the
/// profile, [onAuthor]) with "Creator" for the work's owner and "· 2 hrs
/// ago", the text (B3), then its likes ([WorkLikeButton] in its compact
/// look), Reply and, when the student may, Delete. A reply is inset under
/// its comment by [replyInset].
///
/// No frame draws it: laid out like the class discussion's comments
/// (126), flat on the page.
class WorkCommentTile extends StatelessWidget {
  const WorkCommentTile({
    super.key,
    required this.comment,
    required this.now,
    required this.likeButton,
    required this.onAuthor,
    required this.onReply,
    this.onDelete,
    this.isCreator = false,
  });

  final WorkComment comment;

  /// The time the age is counted to.
  final DateTime now;

  /// The comment's likes, built by the page (it knows what is busy).
  final Widget likeButton;
  final VoidCallback onAuthor;
  final VoidCallback onReply;

  /// Null when the student may not delete it.
  final VoidCallback? onDelete;

  /// The author owns the work.
  final bool isCreator;

  static const replyLabel = 'Reply';
  static const deleteLabel = 'Delete';
  static const creatorLabel = 'Creator';
  static const youLabel = 'You';

  static const avatarSize = 32.0;
  static const _glyphSize = 16.0;

  /// How far a reply sits in: the avatar and the gap after it.
  static const replyInset = avatarSize + AppSpacing.sm;

  /// The key of [commentId]'s name, Reply and Delete.
  static Key authorKeyOf(String commentId) => ValueKey('comment-by-$commentId');
  static Key replyKeyOf(String commentId) =>
      ValueKey('comment-reply-$commentId');
  static Key deleteKeyOf(String commentId) =>
      ValueKey('comment-delete-$commentId');

  /// "You" for the student, else the author's name.
  static String nameOf(WorkComment c) =>
      c.author.isMe ? youLabel : c.author.name;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = nameOf(comment);
    final age = commentAgeLabel(comment.postedAt, now);
    return Padding(
      padding: EdgeInsets.only(
        left: comment.isReply ? replyInset : 0,
        top: AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: avatarSize,
              height: avatarSize,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.sage100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                AppIcons.user,
                size: _glyphSize,
                color: colors.iconAccent,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xxs,
                  children: [
                    Semantics(
                      button: true,
                      label: isCreator ? '$name, $creatorLabel' : name,
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: authorKeyOf(comment.id),
                        behavior: HitTestBehavior.opaque,
                        onTap: onAuthor,
                        child: Text(
                          name,
                          style: AppTypography.b3Bold.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    if (isCreator)
                      Text(
                        creatorLabel,
                        style: AppTypography.c3Bold.copyWith(
                          color: AppColors.sky900,
                        ),
                      ),
                    Text(
                      '· $age',
                      style: AppTypography.c3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs / 2),
                Text(
                  comment.body,
                  style: AppTypography.b3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xxs,
                  children: [
                    likeButton,
                    AppButton(
                      key: replyKeyOf(comment.id),
                      label: replyLabel,
                      leadingIcon: AppIcons.reply,
                      size: AppButtonSize.tiny,
                      style: AppButtonStyle.clear,
                      tone: AppButtonTone.neutral,
                      onPressed: onReply,
                    ),
                    if (onDelete != null)
                      AppButton(
                        key: deleteKeyOf(comment.id),
                        label: deleteLabel,
                        leadingIcon: AppIcons.trash2,
                        size: AppButtonSize.tiny,
                        style: AppButtonStyle.clear,
                        tone: AppButtonTone.neutral,
                        onPressed: onDelete,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
