import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_avatar.dart';
import '../../../../data/models/comment.dart';
import 'quiz_pill.dart';

/// How long ago a comment was posted, as the discussion writes it (126, 128):
/// "30 min ago", "1 hr ago", "5 hrs ago", "1 day ago", "3 days ago".
String commentAgeLabel(DateTime postedAt, DateTime now) {
  final diff = now.difference(postedAt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  if (diff.inDays < 1) {
    final hours = diff.inHours;
    return '$hours ${nounFor(hours, 'hr')} ago';
  }
  return '${countNoun(diff.inDays, 'day')} ago';
}

/// A comment in the class discussion (frame 126, "Comment"; the discussion
/// sheet, 128, lists the same tiles).
///
/// A Grey-50 card, radius 12, padding 12. The header row (60 tall) holds a 32
/// avatar with the green status dot on a Plume-300 circle, the name (B3) over
/// "BSIT - II · 3 days ago" (C3 Grey-500, 6 apart), and the tags ("Most
/// helpful" Sprout, "Creator" Sky) at the end. Then the text (C1, three lines
/// at most, or all of it with [maxBodyLines] null), and a 48-tall row of the
/// Helpful and Reply pills with Report at the end, all bold C3 on Grey-600.
/// The Helpful pill of a "Most helpful" comment is Talon (a Talon-100 fill,
/// Talon-700 label), as 126 draws it, and so is the pill of a comment the
/// student marked ([helpfulMarked]), as the "on" look (INC-38: 128 draws the
/// Talon pill on its Creator comment and a grey one on its Most helpful
/// comment, and no marked state; the one rule that fits 126 is kept and the
/// mark borrows it).
///
/// The design has no status data, so every avatar shows the dot.
class QuestionCommentTile extends StatelessWidget {
  const QuestionCommentTile({
    super.key,
    required this.comment,
    required this.now,
    required this.onHelpful,
    required this.onReply,
    required this.onReport,
    this.helpfulMarked = false,
    this.maxBodyLines = bodyLines,
  });

  final Comment comment;

  /// The time the age is counted to.
  final DateTime now;
  final VoidCallback onHelpful;
  final VoidCallback onReply;
  final VoidCallback onReport;

  /// The student marked this comment helpful: its Helpful pill is Talon.
  final bool helpfulMarked;

  /// How many lines of the text show before it is cut; null shows all of it
  /// (the discussion sheet, where the comments are read in full).
  final int? maxBodyLines;

  /// Padding inside the card, and the radius (spec 126: 12 and 12).
  static const padding = AppSpacing.sm;
  static const radius = AppRadii.sm;

  /// Vertical padding of the header row, and the gaps in it.
  static const headerPadding = AppSpacing.sm;
  static const headerGap = AppSpacing.sm;
  static const tagGap = AppSpacing.xxs;

  /// Gap between the parts of the meta line (spec 126: 6).
  static const metaGap = 6.0;

  /// Vertical padding of the buttons row, and the height of its pills.
  static const buttonsPadding = AppSpacing.xs;
  static const pillHeight = 32.0;
  static const pillGap = AppSpacing.xs;

  static const iconSize = 16.0;

  /// The body is cut after this many lines, unless [maxBodyLines] says
  /// otherwise.
  static const bodyLines = 3;

  Color _tagFill(CommentTag tag) => switch (tag) {
    CommentTag.mostHelpful => AppColors.sprout100,
    CommentTag.creator => AppColors.sky100,
  };

  Color _tagText(CommentTag tag) => switch (tag) {
    CommentTag.mostHelpful => AppColors.sprout900,
    CommentTag.creator => AppColors.sky900,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highlighted =
        helpfulMarked || comment.tags.contains(CommentTag.mostHelpful);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: headerPadding),
              child: Row(
                children: [
                  AppAvatar.letter(
                    letter: comment.authorName,
                    showStatus: true,
                    backgroundColor: AppColors.plume300,
                  ),
                  const SizedBox(width: headerGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          comment.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.b3.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        _MetaLine(
                          meta: comment.authorMeta,
                          age: commentAgeLabel(comment.postedAt, now),
                        ),
                      ],
                    ),
                  ),
                  for (final tag in CommentTag.values)
                    if (comment.tags.contains(tag)) ...[
                      const SizedBox(width: tagGap),
                      QuizPill(
                        label: tag.label,
                        color: _tagFill(tag),
                        textColor: _tagText(tag),
                      ),
                    ],
                ],
              ),
            ),
            Text(
              comment.body,
              maxLines: maxBodyLines,
              // An ellipsis with no line limit would cut the text to one line.
              overflow: maxBodyLines == null
                  ? TextOverflow.clip
                  : TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(color: colors.textPrimary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: buttonsPadding),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: pillGap,
                      runSpacing: pillGap,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _Pill(
                          label: 'Helpful · ${comment.helpfulCount}',
                          icon: AppIcons.lightbulb,
                          fill: highlighted ? AppColors.talon100 : null,
                          color: highlighted
                              ? AppColors.talon700
                              : AppColors.grey600,
                          selected: helpfulMarked,
                          onTap: onHelpful,
                        ),
                        _Pill(
                          label: 'Reply',
                          icon: AppIcons.reply,
                          color: AppColors.grey600,
                          onTap: onReply,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: pillGap),
                  _Pill(
                    label: 'Report',
                    color: AppColors.grey600,
                    bold: false,
                    onTap: onReport,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "BSIT - II · 3 days ago": C3 Grey-500 around a C1 dot, 6 apart.
class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.meta, required this.age});

  final String meta;
  final String age;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.c3.copyWith(
      color: context.colors.textSecondary,
    );
    return Row(
      children: [
        Flexible(
          child: Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        const SizedBox(width: QuestionCommentTile.metaGap),
        Text(
          '·',
          style: AppTypography.c1.copyWith(color: context.colors.textSecondary),
        ),
        const SizedBox(width: QuestionCommentTile.metaGap),
        Flexible(
          child: Text(
            age,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// A button of a comment's row ("List (Left Item)"): 32 tall, 8 at the sides,
/// an optional 16 icon 8 before a C3 label, fully rounded, with an optional
/// [fill]. [bold] is the 700 override of Helpful and Reply.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
    this.fill,
    this.bold = true,
    this.selected,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color? fill;
  final bool bold;

  /// Whether a screen reader hears the button as on: the student marked it
  /// (null for a button that has no on state).
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = bold ? AppTypography.c3Bold : AppTypography.c3;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: QuestionCommentTile.pillHeight,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.xxl),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: QuestionCommentTile.iconSize,
                      color: color,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style.copyWith(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
