import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// The 5-digit reset code of AP2: a row of boxes, one digit each, over one
/// hidden text field (digits only, at most [length]), so typing, deleting
/// and pasting a whole code work as in any field. The box the next digit
/// goes to is ringed while the field has focus. [errorText] turns the
/// borders ember and shows under the row.
///
/// AP2's boxes are about 50 × 45 with an 18 gap, a Sage-500 border and a
/// light sage fill; at 360 wide they share the width.
class ResetCodeField extends StatefulWidget {
  const ResetCodeField({
    super.key,
    required this.controller,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  /// Digits in a reset code.
  static const length = 5;

  /// Read by screen readers for the whole row.
  static const semanticLabel = 'Reset code';

  static const boxWidth = 50.0;
  static const boxHeight = 46.0;
  static const gap = 18.0;
  static const borderWidth = 2.0;

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  State<ResetCodeField> createState() => _ResetCodeFieldState();
}

class _ResetCodeFieldState extends State<ResetCodeField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
    widget.controller.addListener(_redraw);
  }

  @override
  void didUpdateWidget(ResetCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_redraw);
      widget.controller.addListener(_redraw);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    _focus.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    final error = widget.errorText;
    final next = math.min(code.length, ResetCodeField.length - 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: ResetCodeField.boxHeight,
          child: Stack(
            children: [
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const gaps =
                        ResetCodeField.gap * (ResetCodeField.length - 1);
                    final width = math.min(
                      ResetCodeField.boxWidth,
                      (constraints.maxWidth - gaps) / ResetCodeField.length,
                    );
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < ResetCodeField.length; i++) ...[
                          if (i > 0) const SizedBox(width: ResetCodeField.gap),
                          _Box(
                            width: width,
                            digit: i < code.length ? code[i] : null,
                            active: _focus.hasFocus && i == next,
                            error: error != null,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              // The real field: invisible, over the boxes, so a tap focuses
              // it and the keyboard types into it.
              Positioned.fill(
                child: Semantics(
                  label: ResetCodeField.semanticLabel,
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(ResetCodeField.length),
                      ],
                      showCursor: false,
                      enableInteractiveSelection: false,
                      decoration: const InputDecoration.collapsed(
                        hintText: null,
                      ),
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            error,
            textAlign: TextAlign.center,
            style: AppTypography.b3.copyWith(color: AppColors.ember500),
          ),
        ],
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.digit,
    required this.active,
    required this.error,
  });

  final double width;
  final String? digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final border = error
        ? AppColors.ember500
        : active
        ? AppColors.sage700
        : AppColors.sage500;
    return Container(
      width: width,
      height: ResetCodeField.boxHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.sage100,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.xs)),
        border: Border.all(color: border, width: ResetCodeField.borderWidth),
      ),
      child: Text(
        digit ?? '',
        style: AppTypography.h5.copyWith(color: context.colors.textPrimary),
      ),
    );
  }
}
