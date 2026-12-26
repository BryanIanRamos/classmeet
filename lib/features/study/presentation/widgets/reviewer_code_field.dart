import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/code/code_language.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/inputs/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../create/presentation/widgets/manual_quiz_field_row.dart';

/// A code block being written (D-50: no Figma frame), in the reviewer
/// editor and on the manual question page: the language ([AppDropdown],
/// medium) with a remove button beside it, then the code in a field
/// ([ManualQuizFieldRow] in its code mode, Code/Body, at least
/// [minLines] lines). 8 apart.
///
/// The language is a name ([CodeLanguage.name], or empty for "Code", no
/// colours), as the models keep it.
class ReviewerCodeField extends StatelessWidget {
  const ReviewerCodeField({
    super.key,
    required this.controller,
    required this.language,
    required this.onCode,
    required this.onLanguage,
    required this.removeLabel,
    this.onRemove,
    this.focusNode,
    this.languageKey,
    this.fieldKey,
    this.removeKey,
  });

  final TextEditingController controller;

  /// The language's name; empty for none.
  final String language;
  final ValueChanged<String> onCode;

  /// Called with the chosen language's name (empty for "Code").
  final ValueChanged<String> onLanguage;

  /// Read by screen readers on the remove button.
  final String removeLabel;

  /// Null hides the remove button.
  final VoidCallback? onRemove;
  final FocusNode? focusNode;
  final Key? languageKey;
  final Key? fieldKey;
  final Key? removeKey;

  static const languageLabel = 'Language';
  static const codeLabel = 'Code';
  static const codeHint = 'Type or paste the code';

  /// How many lines the code field shows at least.
  static const minLines = 4;

  /// The name kept for [language]: empty for [CodeLanguage.plain].
  static String nameOf(CodeLanguage language) =>
      language == CodeLanguage.plain ? '' : language.name;

  @override
  Widget build(BuildContext context) {
    final onRemove = this.onRemove;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppDropdown<CodeLanguage>(
                key: languageKey,
                label: languageLabel,
                size: AppTextFieldSize.medium,
                leadingIcon: AppIcons.codeXml,
                value: CodeLanguage.fromName(language),
                items: [
                  for (final l in CodeLanguage.values)
                    AppDropdownItem(value: l, label: l.label),
                ],
                onChanged: (l) => onLanguage(nameOf(l)),
              ),
            ),
            if (onRemove != null) ...[
              const SizedBox(width: AppSpacing.xs),
              AppButton.icon(
                key: removeKey,
                icon: AppIcons.x,
                semanticLabel: removeLabel,
                onPressed: onRemove,
                size: AppButtonSize.small,
                tone: AppButtonTone.neutral,
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ManualQuizFieldRow(
          key: fieldKey,
          label: codeLabel,
          hint: codeHint,
          controller: controller,
          focusNode: focusNode,
          onChanged: onCode,
          multiline: true,
          minLines: minLines,
          code: true,
          textStyle: AppTypography.code.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
      ],
    );
  }
}
