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
/// With [onTap] the picture, name and line are one button (D-43: it opens
/// the person's profile), read as [semanticLabel] or "Name, line"; the
/// [trailing] action stays apart.
///
/// Lo-fi type (INC-95): name S2 (drawn 15/600), line C1 Grey-500 (drawn
/// 12); 12 between the parts.
class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.name,
    this.line = '',
    this.trailing,
    this.onTap,
    this.personKey,
    this.semanticLabel,
  });

  final String name;
  final String line;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// The key of the tappable part, for tests.
  final Key? personKey;
  final String? semanticLabel;

  /// The default [personKey] for [personId]'s row.
  static Key tapKeyOf(String personId) => ValueKey('person-tap-$personId');

  static const avatarSize = 44.0;
  static const _glyphSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final trailing = this.trailing;
    final onTap = this.onTap;
    final person = Row(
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
      ],
    );
    return Row(
      children: [
        Expanded(
          child: onTap == null
              ? person
              : Semantics(
                  button: true,
                  label:
                      semanticLabel ??
                      [name, line].where((p) => p.isNotEmpty).join(', '),
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: personKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: onTap,
                    child: person,
                  ),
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
