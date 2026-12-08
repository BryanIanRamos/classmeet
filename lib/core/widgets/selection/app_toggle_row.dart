import 'package:flutter/material.dart';

import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../layout/app_tap_target.dart';
import 'app_toggle.dart';

/// The text size of an [AppToggleRow], with its height when the title and
/// the caption fit on one line each.
enum AppToggleRowSize {
  /// C2 title over a C3 caption (115 "Quiz preferences", 123 "Game
  /// settings"): 16 + 4 + 14.
  small(AppTypography.c2, AppTypography.c3, 34),

  /// B4 title over a C1 caption (90 Downloads settings): 20 + 4 + 16.
  medium(AppTypography.b4, AppTypography.c1, 40);

  const AppToggleRowSize(this.titleStyle, this.captionStyle, this.height);

  final TextStyle titleStyle;
  final TextStyle captionStyle;

  /// The row's height with one-line texts.
  final double height;
}

/// A setting with a toggle (115 "Quiz preferences", 123 "Game settings", 90
/// Downloads): the title (Grey-900) over a caption (Grey-500), 4 apart, and
/// an [AppToggle] 16 from them, centred. [size] picks the text styles.
///
/// The row is as tall as its text, also under a bounded parent. The text
/// wraps before it runs into the toggle. Screen readers hear one switch with
/// the title and the caption. A null [onChanged] disables it.
class AppToggleRow extends StatelessWidget {
  const AppToggleRow({
    super.key,
    required this.title,
    required this.caption,
    required this.value,
    required this.onChanged,
    this.size = AppToggleRowSize.small,
  });

  /// Space between the title and the caption.
  static const textGap = AppSpacing.xxs;

  /// Space between the text and the toggle.
  static const toggleGap = AppSpacing.md;

  final String title;
  final String caption;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final AppToggleRowSize size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // One labelled node, at least 48 tall (13.3).
    return AppTapTarget(
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: size.titleStyle.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: textGap),
                Text(
                  caption,
                  style: size.captionStyle.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: toggleGap),
          AppToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
