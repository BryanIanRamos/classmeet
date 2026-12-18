import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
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
/// [minLines] lines: the notes of a written reviewer (D-41).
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
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final bool multiline;
  final int minLines;

  @override
  State<ManualQuizFieldRow> createState() => _ManualQuizFieldRowState();
}

class _ManualQuizFieldRowState extends State<ManualQuizFieldRow> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      // The field's own node takes the box's taps for screen readers.
      excludeFromSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          border: Border.all(color: AppColors.grey300),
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
                  minLines: widget.minLines,
                  maxLines: null,
                  keyboardType: widget.multiline
                      ? TextInputType.multiline
                      : TextInputType.text,
                  textInputAction: widget.multiline
                      ? TextInputAction.newline
                      : widget.textInputAction,
                  textCapitalization: widget.textCapitalization,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                  cursorColor: AppColors.sage500,
                  decoration: InputDecoration.collapsed(
                    hintText: widget.hint,
                    hintStyle: AppTypography.c1.copyWith(
                      color: colors.textGrey,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
