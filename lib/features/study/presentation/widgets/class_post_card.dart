import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../data/models/classroom.dart';
import 'class_attachment_row.dart';

/// A teacher's post on a class's stream (CF2): the author with a Sage-100
/// avatar and "2h ago", the text, then the attached material
/// ([ClassAttachmentRow]) or "Review missed items".
///
/// A 1 Grey-300 outline, radius 16 (drawn 14), padded 14, 8 between the
/// blocks; avatar 32 with an 18 Plume user glyph, 10 from the author (B3
/// bold, drawn 13/700) over the time (C1 Grey-500, drawn 11); the text B3
/// (drawn 13); "Review missed items" a small outline button (drawn as a 31
/// tall Grey-300 pill, INC-86).
class ClassPostCard extends StatelessWidget {
  const ClassPostCard({
    super.key,
    required this.post,
    required this.now,
    this.attachment,
    this.onAttachment,
    this.onReviewMissed,
  });

  final ClassPost post;

  /// For "2h ago".
  final DateTime now;

  /// The material [ClassPost.materialId] names, when it is known.
  final ClassMaterial? attachment;
  final VoidCallback? onAttachment;

  /// Shown when the post points to a quiz's missed items.
  final VoidCallback? onReviewMissed;

  static const reviewMissedLabel = 'Review missed items';
  static const avatarSize = 32.0;
  static const _avatarGlyph = 18.0;
  static const _avatarGap = 10.0;
  static const _padding = 14.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final attachment = this.attachment;
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: avatarSize,
                height: avatarSize,
                decoration: const BoxDecoration(
                  color: AppColors.sage100,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  AppIcons.user,
                  size: _avatarGlyph,
                  color: colors.iconAccent,
                ),
              ),
              const SizedBox(width: _avatarGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author,
                      style: AppTypography.b3Bold.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      agoOf(post.postedAt, now),
                      style: AppTypography.c1.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            post.text,
            style: AppTypography.b3.copyWith(color: colors.textPrimary),
          ),
          if (attachment != null) ...[
            const SizedBox(height: AppSpacing.xs),
            ClassAttachmentRow(material: attachment, onTap: onAttachment),
          ],
          if (post.reviewQuizId != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: reviewMissedLabel,
                size: AppButtonSize.small,
                style: AppButtonStyle.outline,
                tone: AppButtonTone.neutral,
                onPressed: onReviewMissed,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
