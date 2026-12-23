import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// A note line: a 20 Sage-100 tile with a 12 Plume icon, 10 from the title
/// over an optional caption. "Your teacher will see" / "Stays private" on
/// "Is this your class?" (CF1), "Set by your teacher" on an assigned quiz
/// (CF5).
///
/// Lo-fi "LF" type (INC-83) maps to the nearest tokens: the title B4 semibold
/// (drawn 13/600), the caption C1 Grey-500 (drawn 11); the tile's radius 6 is
/// drawn as is, since the radius scale starts at 8.
class IconNoteRow extends StatelessWidget {
  const IconNoteRow({
    super.key,
    required this.icon,
    required this.title,
    this.caption,
  });

  final IconData icon;
  final String title;
  final String? caption;

  static const tileSize = 20.0;
  static const iconSize = 12.0;
  static const _tileRadius = 6.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = this.caption;
    return Row(
      children: [
        Container(
          width: tileSize,
          height: tileSize,
          decoration: BoxDecoration(
            color: AppColors.sage100,
            borderRadius: BorderRadius.circular(_tileRadius),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: iconSize, color: colors.iconAccent),
        ),
        const SizedBox(width: _gap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.b4.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (caption != null)
                Text(
                  caption,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
