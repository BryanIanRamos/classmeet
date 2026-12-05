import 'package:flutter/material.dart';

import '../../../../core/widgets/inputs/app_answer_field.dart';

/// The answer box of a typed question, answered in words, not picked: fill
/// in the blank (RQ5) and identification (RQ6, which replaces the
/// provisional box of GAP-16). An [AppAnswerField], "Type your answer…".
///
/// "Done" on the keyboard checks it ([onSubmitted]). The field keeps its own
/// text, so the screen gives it a new key for each question and each try,
/// which empties it.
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

  static const placeholder = AppAnswerField.defaultPlaceholder;

  @override
  Widget build(BuildContext context) {
    return AppAnswerField(
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: (_) => onSubmitted(),
    );
  }
}
