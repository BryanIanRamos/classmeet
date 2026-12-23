import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// Opens the "Paste text" sheet and returns the text the student added, or
/// null when they closed it.
Future<String?> showAddReviewerPasteSheet(BuildContext context) {
  return showAppSheet<String>(
    context,
    builder: (_) => const AddReviewerPasteSheet(),
  );
}

/// The sheet behind the "Paste text" tile of Add reviewer (provisional,
/// GAP-13: the design shows the tile but not what it opens): a "Paste text"
/// title with a close button, a multi-line field and a large "Add" button that
/// waits for some text. "Add" closes the sheet with the text.
///
/// The field looks like [AppTextField] (1.5 outline, radius 12, padding 12,
/// B1 text) but has several lines, which [AppTextField] has no option for
/// (it is a single 48 high line), so it is built here. The sheet rides above
/// the keyboard and opens with the field focused, ready for a paste.
class AddReviewerPasteSheet extends StatefulWidget {
  const AddReviewerPasteSheet({super.key});

  static const title = 'Paste text';
  static const placeholder = 'Paste or type your notes here';
  static const addLabel = 'Add';

  /// The field shows this many lines, and grows to this many.
  static const minLines = 6;
  static const maxLines = 10;

  @override
  State<AddReviewerPasteSheet> createState() => _AddReviewerPasteSheetState();
}

class _AddReviewerPasteSheetState extends State<AddReviewerPasteSheet> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// "Add" or the close button was used and the sheet is on its way out; a
  /// second tap must not pop another route (the screen under it).
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  void _close([String? result]) {
    if (_closing) return;
    _closing = true;
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      // Rides above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheet(
        title: AddReviewerPasteSheet.title,
        onClose: _close,
        footer: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _text,
          builder: (context, value, _) => AppButton(
            label: AddReviewerPasteSheet.addLabel,
            expand: true,
            onPressed: value.text.trim().isEmpty
                ? null
                : () => _close(_text.text),
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.sm)),
            border: Border.all(
              color: _focus.hasFocus ? AppColors.sage500 : AppColors.grey200,
              width: AppTextField.borderWidth,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: TextField(
              controller: _text,
              focusNode: _focus,
              autofocus: true,
              minLines: AddReviewerPasteSheet.minLines,
              maxLines: AddReviewerPasteSheet.maxLines,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: AppTypography.b1.copyWith(color: colors.textPrimary),
              cursorColor: AppColors.sage500,
              decoration: InputDecoration(
                isCollapsed: true,
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                hintText: AddReviewerPasteSheet.placeholder,
                hintStyle: AppTypography.b1.copyWith(color: colors.textGrey),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
