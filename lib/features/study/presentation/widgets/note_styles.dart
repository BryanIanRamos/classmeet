import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/styled_text.dart';

/// How written notes look (D-42), in the reader and in the editor.
///
/// - Bold is Plus Jakarta Sans Bold (700); italic is slanted.
/// - The colours are the darker shades of the palette, so the text stays
///   readable on white: Ember-700, Talon-700, Sprout-700, Sky-900 and
///   Sage-500; plain keeps the text's own colour.
/// - The sizes are C1 (12/16), the text's own (B3, 14/20, in the reader)
///   and S1 (18/28).
abstract final class NoteStyles {
  /// The colour of [tint]; null keeps the text's own.
  static Color? colorOf(TextTint tint) => switch (tint) {
    TextTint.plain => null,
    TextTint.red => AppColors.ember700,
    TextTint.orange => AppColors.talon700,
    TextTint.green => AppColors.sprout700,
    TextTint.blue => AppColors.sky900,
    TextTint.teal => AppColors.sage500,
  };

  /// What [marks] change on the text around them; null when nothing.
  static TextStyle? of(TextMarks marks) {
    if (marks.isPlain) return null;
    // A size brings its token's metrics; its weight stays Regular unless
    // the text is bold (S1 is SemiBold on its own).
    final size = switch (marks.size) {
      TextSize.small => AppTypography.c1,
      TextSize.normal => null,
      TextSize.large => AppTypography.s1,
    };
    return (size ?? const TextStyle()).copyWith(
      fontWeight: marks.bold
          ? FontWeight.w700
          : (size == null ? null : FontWeight.w400),
      fontStyle: marks.italic ? FontStyle.italic : null,
      color: colorOf(marks.tint),
    );
  }
}
