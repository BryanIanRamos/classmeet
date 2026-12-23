import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/classroom.dart';

/// A class material attached to a post (CF2): a Sage-100 thumbnail, the
/// title ("Reviewer: 1NF to 3NF") over its caption ("Teacher reviewer · 12
/// min read"), in a 1 Grey-300 outline, radius 12 (drawn 10), padded 10/8.
///
/// The thumbnail is drawn as an empty square (lo-fi); a glyph of the
/// material's kind sits on it (INC-86). The title is C1 semibold, the
/// caption C1 Grey-500 (drawn 12/600 and 11).
class ClassAttachmentRow extends StatelessWidget {
  const ClassAttachmentRow({super.key, required this.material, this.onTap});

  final ClassMaterial material;
  final VoidCallback? onTap;

  static const thumbSize = 28.0;
  static const _glyphSize = 16.0;
  static const _gap = 10.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);

  /// "PDF · 24 pages", "PDF · 31 pages · Read", "Teacher reviewer · 12 min
  /// read", "10 items · Best score 80%" (CF2, CF3).
  static String captionOf(ClassMaterial m) => switch (m.kind) {
    ClassMaterialKind.slides => [
      'PDF',
      if (m.pages case final n?) countNoun(n, 'page'),
      if (m.isRead) 'Read',
    ].join(' · '),
    ClassMaterialKind.reviewer => [
      'Teacher reviewer',
      if (m.readMinutes case final n?) '$n min read',
    ].join(' · '),
    ClassMaterialKind.practiceSet => [
      if (m.itemCount case final n?) countNoun(n, 'item'),
      if (m.bestPercent case final p?) 'Best score $p%',
    ].join(' · '),
  };

  static IconData iconOf(ClassMaterialKind kind) => switch (kind) {
    ClassMaterialKind.slides => AppIcons.fileText,
    ClassMaterialKind.reviewer => AppIcons.bookOpen,
    ClassMaterialKind.practiceSet => AppIcons.clipboardCheck,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = captionOf(material);
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: _padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            border: Border.all(color: AppColors.grey300),
          ),
          child: Row(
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
                  iconOf(material.kind),
                  size: _glyphSize,
                  color: colors.iconSecondaryAccent,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      material.title,
                      style: AppTypography.c1.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (caption.isNotEmpty)
                      Text(
                        caption,
                        style: AppTypography.c1.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
