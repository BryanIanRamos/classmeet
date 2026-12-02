import 'package:flutter/material.dart';

import '../../../../core/widgets/inputs/app_text_field.dart';

/// The answer box of an identification question, which is answered in words,
/// not picked (GAP-16: the design has no typed question, so this is a plain
/// outline field in the look of the sign-up fields; provisional).
///
/// Keyboard suggestions are off: they would spell the answer. "Done" on the
/// keyboard checks it ([onSubmitted]). The field keeps its own text, so the
/// screen gives it a new key for each question and each try, which empties it.
class QuestionTypedAnswer extends StatelessWidget {
  const QuestionTypedAnswer({
    super.key,
    required this.onChanged,
    required this.onSubmitted,
    this.enabled = true,
  });

  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final bool enabled;

  static const placeholder = 'Type your answer';

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      placeholder: placeholder,
      enabled: enabled,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: onChanged,
      onSubmitted: (_) => onSubmitted(),
    );
  }
}
