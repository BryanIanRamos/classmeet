import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

/// The tint of an [AppStatusCard], named after what the page reports.
enum AppStatusTone {
  /// Sage-100: a step or a place (sign-in, scan, your reviewers, create).
  sage(AppColors.sage100),

  /// Talon-50: rewards and problems (Talon history, daily quiz, interrupted,
  /// not enough Talons).
  talon(AppColors.talon50),

  /// Sprout-50: something finished (welcome back, saved, ready, complete).
  sprout(AppColors.sprout50);

  const AppStatusTone(this.fill);

  final Color fill;
}

/// The tinted card at the top of the v2 status pages (Figma "Introduction",
/// e.g. AH1, CS3, CP4, AQ4): a small [eyebrow] ("CARAGA STATE UNIVERSITY",
/// C2), the [title] (H5), an optional [body] (B3), all Grey-900, and an
/// optional [icon] in the top-right corner (the "Section glyph": 22, Sage-500,
/// 12 from the top and 18 from the right).
///
/// Radius 16; 14 above and below, 16 at the sides, 7 between the rows. The
/// eyebrow keeps clear of the icon; the title and body run under it, as drawn.
class AppStatusCard extends StatelessWidget {
  const AppStatusCard({
    super.key,
    required this.eyebrow,
    required this.title,
    this.body,
    this.icon,
    this.tone = AppStatusTone.sage,
  });

  final String eyebrow;
  final String title;
  final String? body;
  final IconData? icon;
  final AppStatusTone tone;

  /// Padding above and below the rows (spec: 14).
  static const verticalPadding = 14.0;

  /// Padding at the sides (spec: 16).
  static const horizontalPadding = AppSpacing.md;

  /// Gap between eyebrow, title and body (spec: 7).
  static const rowGap = 7.0;

  /// Size of the corner icon.
  static const iconSize = 22.0;

  /// The corner icon's offset from the top and right edges.
  static const iconTop = AppSpacing.sm;
  static const iconRight = 18.0;

  /// Space the eyebrow keeps free for the icon (its right inset reaches the
  /// icon's left edge plus a 4 gap).
  static const eyebrowIconClearance =
      iconRight + iconSize - horizontalPadding + AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final text = context.colors.textPrimary;
    final icon = this.icon;
    final body = this.body;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    right: icon == null ? 0 : eyebrowIconClearance,
                  ),
                  child: Text(
                    eyebrow,
                    style: AppTypography.c2.copyWith(color: text),
                  ),
                ),
                const SizedBox(height: rowGap),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTypography.h5.copyWith(color: text),
                  ),
                ),
                if (body != null) ...[
                  const SizedBox(height: rowGap),
                  Text(body, style: AppTypography.b3.copyWith(color: text)),
                ],
              ],
            ),
          ),
          if (icon != null)
            Positioned(
              top: iconTop,
              right: iconRight,
              child: ExcludeSemantics(
                child: Icon(
                  icon,
                  key: const ValueKey('status-card-icon'),
                  size: iconSize,
                  color: AppColors.sage500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
