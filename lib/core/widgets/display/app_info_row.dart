import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_semantic_colors.dart';
import '../../theme/app_typography.dart';

/// An outlined row of the v2 status pages (Figma "Details" children, e.g.
/// AH1 "School account", AH4 history rows, CS4 reviewer rows): a [title]
/// (S2 Grey-900) over a [caption] (C1 Grey-500), on Grey-50 with a 1 Grey-300
/// border inside the box, radius 16, 12 above and below, 14 at the sides, 3
/// between the lines.
///
/// With [onTap] the row is a button and its title ends in "  ›", as the
/// designs write it (CS4, CS5, CS8, AH6). [child] adds content under the
/// caption (an editor field, a list of steps), 8 below it.
class AppInfoRow extends StatelessWidget {
  const AppInfoRow({
    super.key,
    required this.title,
    this.caption,
    this.onTap,
    this.child,
  });

  final String title;
  final String? caption;
  final VoidCallback? onTap;
  final Widget? child;

  /// Padding above and below (spec: 12) and at the sides (spec: 14).
  static const verticalPadding = 12.0;
  static const horizontalPadding = 14.0;

  /// Gap between the title and the caption (spec: 3).
  static const lineGap = 3.0;

  /// Gap above [child].
  static const childGap = 8.0;

  /// Border width (in layout).
  static const borderWidth = 1.0;

  /// What a tappable title ends with.
  static const chevron = '  ›';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = this.caption;
    final child = this.child;
    final onTap = this.onTap;
    final row = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Padding(
        // The border is laid out (INC-14): the padding starts inside it, so
        // a two-line row is 1 + 12 + 24 + 3 + 16 + 12 + 1 = 69 tall.
        padding: const EdgeInsets.symmetric(
          horizontal: horizontalPadding + borderWidth,
          vertical: verticalPadding + borderWidth,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              onTap == null ? title : '$title$chevron',
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
            if (caption != null) ...[
              const SizedBox(height: lineGap),
              Text(
                caption,
                style: AppTypography.c1.copyWith(color: AppColors.grey500),
              ),
            ],
            if (child != null) ...[const SizedBox(height: childGap), child],
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: caption == null ? title : '$title, $caption',
      excludeSemantics: true,
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: row,
        ),
      ),
    );
  }
}
