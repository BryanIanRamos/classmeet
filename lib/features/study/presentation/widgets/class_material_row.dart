import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../data/models/classroom.dart';
import 'class_attachment_row.dart';

/// One material on a class's Materials tab (CF3): a 36 Sage-100 thumbnail
/// with the kind's glyph, the title ("Lecture slides: Normalization") over
/// its caption ("PDF · 24 pages"), and "New" on the right when it is new.
///
/// A plain row is padded 10/12 in a 1 Grey-300 outline, radius 12, 12
/// between thumbnail and text. With [actions] (a reviewer's "Read", "AI
/// Explain", "Flashcards") it becomes a card padded 14, radius 16 (drawn
/// 14), with the actions 8 under the row and 8 apart. Lo-fi type (INC-86):
/// title B4 semibold (drawn 13/600), caption C1 Grey-500 (drawn 11), "New"
/// a filled accent badge (drawn 22 tall, radius 12).
class ClassMaterialRow extends StatelessWidget {
  const ClassMaterialRow({
    super.key,
    required this.material,
    this.onTap,
    this.actions = const [],
  });

  final ClassMaterial material;

  /// Opens the material; null when it has nowhere to go.
  final VoidCallback? onTap;
  final List<Widget> actions;

  static const newLabel = 'New';
  static const thumbSize = 36.0;
  static const _glyphSize = 20.0;
  static const _rowPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.sm,
    vertical: 10,
  );
  static const _cardPadding = 14.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = ClassAttachmentRow.captionOf(material);
    final row = Row(
      children: [
        Container(
          width: thumbSize,
          height: thumbSize,
          decoration: BoxDecoration(
            color: AppColors.sage100,
            borderRadius: BorderRadius.circular(AppRadii.xs),
          ),
          alignment: Alignment.center,
          child: Icon(
            ClassAttachmentRow.iconOf(material.kind),
            size: _glyphSize,
            color: colors.iconSecondaryAccent,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                material.title,
                style: AppTypography.b4.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (caption.isNotEmpty)
                Text(
                  caption,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
            ],
          ),
        ),
        if (material.isNew) ...[
          const SizedBox(width: AppSpacing.sm),
          const AppBadge(label: newLabel, style: AppBadgeStyle.filled),
        ],
      ],
    );
    final plain = actions.isEmpty;
    final body = Container(
      padding: plain ? _rowPadding : const EdgeInsets.all(_cardPadding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(plain ? AppRadii.sm : AppRadii.md),
        border: Border.all(color: AppColors.grey300),
      ),
      child: plain
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row,
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: actions,
                ),
              ],
            ),
    );
    final onTap = this.onTap;
    if (onTap == null) return body;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: body,
      ),
    );
  }
}
