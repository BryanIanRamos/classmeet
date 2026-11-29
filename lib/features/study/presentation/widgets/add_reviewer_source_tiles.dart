import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../application/add_reviewer_controller.dart';

/// The three source tiles of Add reviewer (frame 86): Take photo, Upload file
/// and Paste text, side by side with 8 between them.
///
/// [selected] is the tile used last, drawn in Sage-500 with white content;
/// the others are Grey-50 with a Grey-300 outline, a grey icon and a grey
/// label. Each tile is a 24 icon over a C2 label, 16 from the edges. Figma
/// lays the selected tile out without its 1 outline, so it is 2 shorter and
/// 2 narrower than the others (80 x 124.67 against 82 x 126.67): kept, as the
/// design shows it, with the tiles top-aligned. A tap on a tile calls
/// [onSelect].
class AddReviewerSourceTiles extends StatelessWidget {
  const AddReviewerSourceTiles({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  /// Gap between the tiles.
  static const gap = AppSpacing.xs;

  /// Icon size.
  static const iconSize = 24.0;

  final AddReviewerSource? selected;
  final ValueChanged<AddReviewerSource> onSelect;

  static const _labels = {
    AddReviewerSource.takePhoto: 'Take photo',
    AddReviewerSource.uploadFile: 'Upload file',
    AddReviewerSource.pasteText: 'Paste text',
  };

  static const _icons = {
    AddReviewerSource.takePhoto: AppIcons.camera,
    AddReviewerSource.uploadFile: AppIcons.upload,
    AddReviewerSource.pasteText: AppIcons.clipboardPaste,
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final source in AddReviewerSource.values) ...[
          if (source != AddReviewerSource.values.first)
            const SizedBox(width: gap),
          Expanded(
            child: _Tile(
              key: ValueKey('source-${source.name}'),
              label: _labels[source]!,
              icon: _icons[source]!,
              selected: source == selected,
              onTap: () => onSelect(source),
            ),
          ),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final contentColor = selected ? colors.iconWhite : colors.iconGrey;
    final card = AppCard(
      color: selected ? AppColors.sage500 : AppColors.grey50,
      pressedColor: selected ? AppColors.sage700 : AppColors.grey100,
      // No outline when selected: Figma's selected tile has none.
      borderColor: selected ? null : AppColors.grey300,
      onTap: onTap,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: AddReviewerSourceTiles.iconSize,
              color: contentColor,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.c2.copyWith(
                color: selected
                    ? colors.textPrimaryWhite
                    : colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
    if (!selected) return card;
    // The outline the other tiles have is missing: 1 less on each side.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppCard.borderWidth),
      child: card,
    );
  }
}
