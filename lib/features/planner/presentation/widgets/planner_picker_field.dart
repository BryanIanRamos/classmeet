import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';

/// A field that opens a picker (AP7 "Date and time": "Tue, Oct 14, 2026",
/// "8:00 AM"): it looks like the DS input at rest (large: 48 tall, radius
/// 12, B1) with a trailing glyph, and calls [onTap].
///
/// Feature-local: `AppTextField` edits text and has no read-only tap
/// target. The lo-fi draws a 52 tall field with a Sage-500 outline; the DS
/// input at rest is Grey-300 (as INC-86 maps CF3's search). [error] paints
/// the outline Ember-500.
class PlannerPickerField extends StatelessWidget {
  const PlannerPickerField({
    super.key,
    required this.value,
    required this.icon,
    required this.semanticLabel,
    this.onTap,
    this.error = false,
  });

  static const iconSize = 20.0;
  static const _size = AppTextFieldSize.large;

  final String value;
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: '$semanticLabel, $value',
      excludeSemantics: true,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_size.radius),
          side: BorderSide(
            color: error ? AppColors.ember500 : AppColors.grey300,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.grey50,
          child: SizedBox(
            height: _size.height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _size.textStyle.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(icon, size: iconSize, color: colors.iconGrey),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
