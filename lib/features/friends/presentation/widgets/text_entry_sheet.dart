import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/repositories/repository_exception.dart';

/// A sheet with one field and an action, for what CF11 and CF12 start but
/// don't draw (GAP-70): "Create group", "Join with code" and "New thread".
///
/// The action waits for text and runs [submit]; its result pops the sheet.
/// A failed [submit] keeps the sheet open with [failedText] under the
/// field. [sampleLabel] fills in [sampleValue], as on Scan class QR.
class TextEntrySheet<T> extends StatefulWidget {
  const TextEntrySheet({
    super.key,
    required this.title,
    required this.label,
    required this.placeholder,
    required this.actionLabel,
    required this.failedText,
    required this.submit,
    this.sampleLabel,
    this.sampleValue,
    this.capitalization = TextCapitalization.sentences,
  });

  final String title;
  final String label;
  final String placeholder;
  final String actionLabel;
  final String failedText;
  final Future<T> Function(String text) submit;
  final String? sampleLabel;
  final String? sampleValue;
  final TextCapitalization capitalization;

  /// Key of the action button.
  static const actionKey = ValueKey('text-entry-action');

  @override
  State<TextEntrySheet<T>> createState() => _TextEntrySheetState<T>();
}

class _TextEntrySheetState<T> extends State<TextEntrySheet<T>> {
  final _controller = TextEditingController();
  var _busy = false;
  var _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _text => _controller.text.trim();

  Future<void> _go() async {
    if (_text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final result = await widget.submit(_text);
      if (mounted) Navigator.pop(context, result);
    } on RepositoryException {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sample = widget.sampleValue;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheet(
        title: widget.title,
        onClose: () => Navigator.pop(context),
        footer: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                key: TextEntrySheet.actionKey,
                label: widget.actionLabel,
                expand: true,
                onPressed: _text.isEmpty || _busy ? null : _go,
              ),
              if (widget.sampleLabel case final label? when sample != null) ...[
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: label,
                  style: AppButtonStyle.clear,
                  expand: true,
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _failed = false;
                          _controller.text = sample;
                        }),
                ),
              ],
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
          child: AppTextField(
            controller: _controller,
            label: widget.label,
            placeholder: widget.placeholder,
            errorText: _failed ? widget.failedText : null,
            status: _failed
                ? AppTextFieldStatus.error
                : AppTextFieldStatus.none,
            textCapitalization: widget.capitalization,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_failed) setState(() => _failed = false);
            },
            onSubmitted: (_) => _go(),
          ),
        ),
      ),
    );
  }
}
