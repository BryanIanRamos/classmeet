import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/review_center.dart';

/// A program on a review center's Programs tab (CF7, the lo-fi "List Row"):
/// a 44 Sage-100 tile with the program's glyph (a person for lectures, a
/// book for modules, INC-106), "FAR · Financial Accounting" over "Prof. Dela
/// Peña · 12 modules · 40% done", and a chevron.
///
/// Padded 8 top and bottom, 12 between the parts. Drawn 15/600 and 13, the
/// title is B3 semibold and the line B3 Grey-500, 2 apart; the tile radius 8
/// (drawn 10), the glyph Plume; the chevron 20, Grey-300.
class ReviewProgramRow extends StatelessWidget {
  const ReviewProgramRow({super.key, required this.program, this.onTap});

  final ReviewProgram program;
  final VoidCallback? onTap;

  static const tileSize = 44.0;
  static const _glyphSize = 24.0;
  static const _chevronSize = 20.0;
  static const _lineGap = 2.0;

  /// "FAR · Financial Accounting", or the title alone.
  static String titleOf(ReviewProgram p) =>
      p.code == null ? p.title : '${p.code} · ${p.title}';

  /// "Prof. Dela Peña · 12 modules · 40% done", "… · Not started".
  static String subtitleOf(ReviewProgram p) => [
    p.reviewer,
    countNoun(p.moduleCount, 'module'),
    if (p.progress <= 0)
      'Not started'
    else
      '${(p.progress * 100).round()}% done',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Container(
                  width: tileSize,
                  height: tileSize,
                  decoration: BoxDecoration(
                    color: AppColors.sage100,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    switch (program.format) {
                      ReviewProgramFormat.lectures => AppIcons.circleUser,
                      ReviewProgramFormat.modules => AppIcons.bookOpen,
                    },
                    size: _glyphSize,
                    color: colors.iconAccent,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleOf(program),
                        style: AppTypography.b3.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: _lineGap),
                      Text(
                        subtitleOf(program),
                        style: AppTypography.b3.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  AppIcons.chevronRight,
                  size: _chevronSize,
                  color: colors.iconLightGrey,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
