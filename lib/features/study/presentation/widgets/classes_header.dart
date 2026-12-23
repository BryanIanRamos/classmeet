import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';

/// The title block and "+ Join class" at the top of My Classes (frame 93,
/// "Frame 1166"): "My Classes" over "Your classes and coursework" on the left,
/// the medium filled button on the right, centred on each other.
///
/// The design's title has no count; the count lives in the "New updates (N)"
/// chip. The caption wraps rather than cuts at 360, where it is a little wider
/// than the room the button leaves.
class ClassesHeader extends StatelessWidget {
  const ClassesHeader({super.key, required this.onJoin});

  /// Opens Join a class.
  final VoidCallback onJoin;

  /// Gap between the title block and the button (Figma gap 10).
  static const gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Classes',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.s1.copyWith(color: colors.textPrimary),
              ),
              Text(
                'Your classes and coursework',
                style: AppTypography.b3.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: gap),
        AppButton(
          label: 'Join class',
          leadingIcon: AppIcons.plus,
          size: AppButtonSize.medium,
          onPressed: onJoin,
        ),
      ],
    );
  }
}
