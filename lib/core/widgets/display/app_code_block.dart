import 'package:flutter/material.dart';

import '../../assets/app_icons.dart';
import '../../code/code_highlighter.dart';
import '../../code/code_language.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_syntax_colors.dart';
import '../../theme/app_typography.dart';

/// How roomy an [AppCodeBlock] is.
enum AppCodeBlockSize {
  /// Reviewers and quiz questions: Code/Body (14/22).
  regular(
    style: AppTypography.code,
    labelStyle: AppTypography.c2,
    padding: AppSpacing.sm,
    gutterPadding: AppSpacing.xs,
    labelIconSize: 14,
  ),

  /// The game modes, where room is short: Code/Small (12/18).
  compact(
    style: AppTypography.codeSmall,
    labelStyle: AppTypography.c3Medium,
    padding: AppSpacing.xs,
    gutterPadding: AppSpacing.xxs,
    labelIconSize: 12,
  );

  const AppCodeBlockSize({
    required this.style,
    required this.labelStyle,
    required this.padding,
    required this.gutterPadding,
    required this.labelIconSize,
  });

  /// The code's text style; the line numbers use it too, so they line up.
  final TextStyle style;

  /// The language label's text style.
  final TextStyle labelStyle;

  /// Space around the code and the label row.
  final double padding;

  /// Space at each side of the line numbers.
  final double gutterPadding;

  final double labelIconSize;

  /// Height of one line of code.
  double get lineHeight => style.fontSize! * style.height!;
}

/// A block of code with coloured syntax and line numbers (D-50: no Figma
/// frame, so the lead drew it after the app's cards).
///
/// White, a 1 Grey-200 border, radius 12. A label row on top names the
/// [language] ("Python"; [CodeLanguage.plain] shows "Code"). The line
/// numbers sit in a Grey-50 gutter on the left. Lines never wrap: a long line
/// scrolls sideways, so the block fits a 360 phone whatever the code. With
/// [maxHeight] the code scrolls up and down inside it (the game modes).
///
/// Display only: nothing runs (D-50). A screen reader reads "[language]
/// code" and then the code.
class AppCodeBlock extends StatelessWidget {
  const AppCodeBlock({
    super.key,
    required this.code,
    this.language = CodeLanguage.plain,
    this.size = AppCodeBlockSize.regular,
    this.maxHeight,
    this.showLineNumbers = true,
  });

  final String code;
  final CodeLanguage language;
  final AppCodeBlockSize size;

  /// The tallest the code part may grow before it scrolls; null: as tall as
  /// the code.
  final double? maxHeight;

  final bool showLineNumbers;

  /// Width of the border.
  static const borderWidth = 1.0;

  /// Gap between the label's icon and its text.
  static const labelGap = AppSpacing.xxs;

  /// Colour of each kind of piece.
  static Color colorOf(CodeTokenKind kind) => switch (kind) {
    CodeTokenKind.plain => AppSyntaxColors.plain,
    CodeTokenKind.keyword => AppSyntaxColors.keyword,
    CodeTokenKind.string => AppSyntaxColors.string,
    CodeTokenKind.number => AppSyntaxColors.number,
    CodeTokenKind.comment => AppSyntaxColors.comment,
    CodeTokenKind.type => AppSyntaxColors.type,
    CodeTokenKind.function => AppSyntaxColors.function,
  };

  /// Keywords are a step bolder, so they read even without colour.
  static FontWeight? weightOf(CodeTokenKind kind) =>
      kind == CodeTokenKind.keyword ? FontWeight.w500 : null;

  /// The code as one span, a line break between the lines.
  static TextSpan spanOf(List<List<CodeToken>> lines) => TextSpan(
    children: [
      for (var i = 0; i < lines.length; i++) ...[
        if (i > 0) const TextSpan(text: '\n'),
        for (final token in lines[i])
          TextSpan(
            text: token.text,
            style: TextStyle(
              color: colorOf(token.kind),
              fontWeight: weightOf(token.kind),
            ),
          ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final lines = CodeHighlighter.lines(code, language);
    final style = size.style.copyWith(color: AppSyntaxColors.plain);
    final pad = size.padding;

    // The gutter and the code share the style and the padding, so they are
    // always the same height.
    Widget body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLineNumbers)
          ExcludeSemantics(
            child: Container(
              key: const ValueKey('code-gutter'),
              color: AppSyntaxColors.gutter,
              padding: EdgeInsets.symmetric(
                horizontal: size.gutterPadding,
                vertical: pad,
              ),
              child: Text(
                [for (var i = 1; i <= lines.length; i++) '$i'].join('\n'),
                textAlign: TextAlign.right,
                softWrap: false,
                style: style.copyWith(color: AppSyntaxColors.lineNumber),
              ),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('code-scroll-x'),
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(pad),
            child: Text.rich(
              spanOf(lines),
              key: const ValueKey('code-text'),
              softWrap: false,
              style: style,
            ),
          ),
        ),
      ],
    );
    final maxHeight = this.maxHeight;
    if (maxHeight != null) {
      body = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          key: const ValueKey('code-scroll-y'),
          child: body,
        ),
      );
    }

    return Semantics(
      container: true,
      label: '${language.label} code',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppSyntaxColors.background,
          // Border.all's width is 1: [borderWidth].
          border: Border.all(color: AppSyntaxColors.border),
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.sm)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.sm - borderWidth),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: pad,
                    vertical: size.gutterPadding,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.codeXml,
                        size: size.labelIconSize,
                        color: AppSyntaxColors.label,
                      ),
                      const SizedBox(width: labelGap),
                      Text(
                        language.label,
                        style: size.labelStyle.copyWith(
                          color: AppSyntaxColors.label,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(
                height: borderWidth,
                thickness: borderWidth,
                color: AppSyntaxColors.border,
              ),
              body,
            ],
          ),
        ),
      ),
    );
  }
}
