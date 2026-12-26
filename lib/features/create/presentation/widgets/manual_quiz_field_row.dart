import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';

/// A field of the manual quiz editor (CP1): an `AppInfoRow` whose caption is
/// the text being written. The [label] ("Quiz title", S2 Grey-900) sits over
/// the field (C1 Grey-500, as CP1 draws the values; the [hint] in Grey-400
/// while it is empty), on Grey-50 with the 1 Grey-300 border, radius 16,
/// 12/14 padding, 3 between. A long text wraps and the row grows; a tap
/// anywhere on the row puts the cursor in the field.
///
/// [multiline] takes line breaks (the Enter key adds one) and shows at least
/// [minLines] lines: the notes of a written reviewer (D-41). The reviewer's
/// notes also give their own [focusNode] (the formatting bar follows it) and
/// a [textStyle] in place of C1 Grey-500 (B3, as the reader shows them,
/// D-42). An [errorText] (a required field left empty) turns the border
/// Ember-500 and shows under the row in C1 Ember-700, 4 below (no frame
/// draws it, INC-116).
///
/// Feature-local: CP1 and the question page edit inside a status row; the
/// reviewer editor (study, D-41) uses it too.
class ManualQuizFieldRow extends StatefulWidget {
  const ManualQuizFieldRow({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.sentences,
    this.multiline = false,
    this.minLines = 1,
    this.focusNode,
    this.textStyle,
    this.errorText,
    this.inputFormatters,
    this.code = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final bool multiline;
  final int minLines;

  /// The field's focus; the row makes its own when null.
  final FocusNode? focusNode;

  /// The text's style (the hint's size too); C1 Grey-500 when null.
  final TextStyle? textStyle;

  /// What is wrong with the field; null when nothing is.
  final String? errorText;

  /// Limits on what can be typed, such as a maximum length.
  final List<TextInputFormatter>? inputFormatters;

  /// Code is written in it (D-50): no autocorrect, suggestions, smart quotes
  /// or dashes, and no capital at the start, so the keyboard never changes
  /// what is typed.
  final bool code;

  @override
  State<ManualQuizFieldRow> createState() => _ManualQuizFieldRowState();
}

class _ManualQuizFieldRowState extends State<ManualQuizFieldRow> {
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style =
        widget.textStyle ??
        AppTypography.c1.copyWith(color: colors.textSecondary);
    final errorText = widget.errorText;
    final row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      // The field's own node takes the box's taps for screen readers.
      excludeFromSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          border: Border.all(
            color: errorText == null ? AppColors.grey300 : AppColors.ember500,
          ),
        ),
        child: Padding(
          // The border is laid out, as in AppInfoRow (INC-14).
          padding: const EdgeInsets.symmetric(
            vertical: AppInfoRow.verticalPadding + AppInfoRow.borderWidth,
            horizontal: AppInfoRow.horizontalPadding + AppInfoRow.borderWidth,
          ),
          // One node, the label and the field, at least 48 tall (13.3).
          child: AppTapTarget(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label,
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppInfoRow.lineGap),
                TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  onChanged: widget.onChanged,
                  inputFormatters: widget.inputFormatters,
                  minLines: widget.minLines,
                  maxLines: null,
                  keyboardType: widget.multiline
                      ? TextInputType.multiline
                      : TextInputType.text,
                  textInputAction: widget.multiline
                      ? TextInputAction.newline
                      : widget.textInputAction,
                  textCapitalization: widget.code
                      ? TextCapitalization.none
                      : widget.textCapitalization,
                  autocorrect: !widget.code,
                  enableSuggestions: !widget.code,
                  smartQuotesType: widget.code
                      ? SmartQuotesType.disabled
                      : null,
                  smartDashesType: widget.code
                      ? SmartDashesType.disabled
                      : null,
                  style: style,
                  cursorColor: AppColors.sage500,
                  decoration: InputDecoration.collapsed(
                    hintText: widget.hint,
                    hintStyle: style.copyWith(color: colors.textGrey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (errorText == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        const SizedBox(height: AppSpacing.xxs),
        Text(
          errorText,
          style: AppTypography.c1.copyWith(color: AppColors.ember700),
        ),
      ],
    );
  }
}
