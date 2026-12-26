import 'dart:ui' show Color;

import 'app_colors.dart';

/// Colours of a code block (D-50; no Figma frame, so the lead picked them
/// from the palette).
///
/// The block is white with a Grey-200 border and a Grey-50 line-number
/// gutter. Every colour that marks code passes WCAG AA (4.5:1) on the white
/// block ([codeColors]); only the line numbers, which are not content, are
/// lighter.
abstract final class AppSyntaxColors {
  /// The block behind the code.
  static const background = AppColors.white;

  /// The line-number column.
  static const gutter = AppColors.grey50;

  /// The block's outline and the gutter's edge.
  static const border = AppColors.grey200;

  /// Line numbers (Grey-400: a guide, not content).
  static const lineNumber = AppColors.grey400;

  /// The language label, e.g. "Python".
  static const label = AppColors.grey500;

  /// Names, operators and punctuation.
  static const plain = AppColors.grey900;

  /// `if`, `def`, `return`, `class` …
  static const keyword = AppColors.plume500;

  /// Quoted text.
  static const string = AppColors.sprout900;

  /// Numbers, and `true` / `false` / `null`.
  static const number = AppColors.talon900;

  /// Comments.
  static const comment = AppColors.grey500;

  /// Built-in types and names that start with a capital (`int`, `String`).
  static const type = AppColors.sky900;

  /// A name right before `(`: a function call or definition.
  static const function = AppColors.ember700;

  /// The colours that mark code, by name; each must pass AA on
  /// [background].
  static const Map<String, Color> codeColors = {
    'plain': plain,
    'keyword': keyword,
    'string': string,
    'number': number,
    'comment': comment,
    'type': type,
    'function': function,
  };
}
