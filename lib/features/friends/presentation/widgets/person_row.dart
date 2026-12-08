import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// A person on the Friends screens (CF8 friends, CF9 people to add, the
/// requests page): a 44 Sage-100 circle with the user glyph, the name over
/// a line, and an optional [trailing] action (a button).
///
/// Lo-fi type (INC-95): name S2 (drawn 15/600), line C1 Grey-500 (drawn
/// 12); 12 between the parts.
class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.name,
    this.line = '',
    this.trailing,
  });

  final String name;
  final String line;
  final Widget? trailing;

  static const avatarSize = 44.0;
  static const _glyphSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final trailing = this.trailing;
    return Row(
      children: [
        Container(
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
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: AppTypography.s2.copyWith(color: colors.textPrimary),
              ),
              if (line.isNotEmpty)
                Text(
                  line,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ],
    );
  }
}
