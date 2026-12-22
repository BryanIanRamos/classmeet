import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// "Delete this comment?" with Cancel and Delete (D-43; the app's own
/// copy). A comment with replies says they go too. True when the student
/// deletes; Cancel, the scrim or Back keep it.
Future<bool> showDeleteCommentSheet(
  BuildContext context, {
  required bool hasReplies,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (_) => DeleteCommentSheet(hasReplies: hasReplies),
    ) ??
    false;

class DeleteCommentSheet extends StatelessWidget {
  const DeleteCommentSheet({super.key, required this.hasReplies});

  final bool hasReplies;

  static const title = 'Delete this comment?';
  static const body = "It's gone for everyone. This can't be undone.";
  static const bodyWithReplies =
      "It's gone for everyone, with its replies. This can't be undone.";
  static const cancelLabel = 'Cancel';
  static const deleteLabel = 'Delete';

  static const deleteKey = ValueKey('delete-comment');
  static const cancelKey = ValueKey('delete-comment-cancel');

  @override
  Widget build(BuildContext context) => AppSheet(
    title: title,
    footer: Row(
      children: [
        Expanded(
          child: AppButton(
            key: cancelKey,
            label: cancelLabel,
            style: AppButtonStyle.outline,
            tone: AppButtonTone.neutral,
            expand: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppButton(
            key: deleteKey,
            label: deleteLabel,
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    ),
    child: Text(
      hasReplies ? bodyWithReplies : body,
      style: AppTypography.b3.copyWith(color: context.colors.textSecondary),
    ),
  );
}
