import 'package:flutter/material.dart';

import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import 'app_toggle.dart';

/// A setting with a toggle (115 "Quiz preferences", 123 "Game settings"): the
/// title (C2) over a caption (C3 Grey-500), 4 apart, and an [AppToggle] 16
/// from them, centred.
///
/// The row is as tall as its text, also under a bounded parent. The text
/// wraps before it runs into the toggle. Screen readers hear one
/// switch with the title and the caption. A null [onChanged] disables it.
class AppToggleRow extends StatelessWidget {
  const AppToggleRow({
    super.key,
    required this.title,
    required this.caption,
    required this.value,
    required this.onChanged,
  });

  /// Space between the title and the caption.
  static const textGap = AppSpacing.xxs;

  /// Space between the text and the toggle.
  static const toggleGap = AppSpacing.md;

  final String title;
  final String caption;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.c2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: textGap),
                Text(
                  caption,
                  style: AppTypography.c3.copyWith(color: colors.textSecondary),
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
