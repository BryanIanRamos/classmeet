import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_semantic_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

/// The answer box of a typed quiz question (v2 RQ5 fill in the blank, RQ6
/// identification, "Answer field"): the typed counterpart of
/// `AppAnswerOption`.
///
/// 46 tall for one line: Grey-50 with a 1 Sage-500 border laid out outside
/// the 12 padding (Figma "(in layout)"), radius 16, B3 text in Grey-900 and
/// the placeholder in Grey-500. Not designed, so assumed: focused, the fill
/// turns Sage-50 (as the DS filled input); disabled, the border is Grey-200
/// and the text Grey-400.
///
/// Keyboard suggestions and autocorrect are off, as they would spell the
/// answer, and the keyboard's action is "Done" ([onSubmitted]). The field
/// keeps its own text: give it a new key to empty it.
class AppAnswerField extends StatefulWidget {
  const AppAnswerField({
    super.key,
    this.placeholder = defaultPlaceholder,
    this.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
  });

  final String placeholder;
  final bool enabled;
  final bool autofocus;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// The design's placeholder (RQ5, RQ6).
  static const defaultPlaceholder = 'Type your answer…';

  /// Border width, laid out outside the padding.
  static const borderWidth = 1.0;

  /// Height for one line: 1 + 12 + 20 + 12 + 1.
  static const height = 46.0;

  /// Box shown by the test finders.
  static const boxKey = ValueKey<String>('AppAnswerField.box');

  @override
  State<AppAnswerField> createState() => _AppAnswerFieldState();
}

class _AppAnswerFieldState extends State<AppAnswerField> {
  FocusNode? _ownFocus;
  bool _focused = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'answer'));

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(AppAnswerField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownFocus)?.removeListener(_onFocus);
      _focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = widget.enabled;
    const style = AppTypography.b3;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? _focusNode.requestFocus : null,
      child: DecoratedBox(
        key: AppAnswerField.boxKey,
        decoration: BoxDecoration(
          color: enabled && _focused ? AppColors.sage50 : AppColors.grey50,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          border: Border.all(
            color: enabled ? AppColors.sage500 : AppColors.grey200,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(
            AppSpacing.sm + AppAnswerField.borderWidth,
          ),
          child: TextField(
            focusNode: _focusNode,
            enabled: enabled,
            autofocus: widget.autofocus,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: style.copyWith(
              color: enabled ? colors.textPrimary : colors.textGrey,
            ),
            cursorColor: AppColors.sage500,
            cursorHeight: style.fontSize! * 1.25,
            decoration: InputDecoration(
              isCollapsed: true,
              isDense: true,
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              hintText: widget.placeholder,
              hintStyle: style.copyWith(color: AppColors.grey500),
            ),
          ),
        ),
      ),
    );
  }
}
