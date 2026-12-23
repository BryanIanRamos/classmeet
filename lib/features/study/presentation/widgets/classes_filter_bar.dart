import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Which classes My Classes lists.
enum ClassesFilter { all, newUpdates }

/// The "All" and "New updates (N)" chips under the title (frame 93, "Navbar
/// Top" with two middle items).
///
/// Two equal halves, each 32 high with radius 16 and a centred B2 label. The
/// selected one is filled Grey-200 with the primary text colour; the other has
/// no fill and Grey-500 text. This is not the tonal chip of Notifications and
/// Search, whose selected chip is a Sage-500 fill (frames 11, 12).
///
/// The label's side padding is 8, not the design's 12, so "New updates (3)"
/// still fits one line at 360.
class ClassesFilterBar extends StatelessWidget {
  const ClassesFilterBar({
    super.key,
    required this.selected,
    required this.newUpdates,
    required this.onSelected,
  });

  final ClassesFilter selected;

  /// How many classes have new updates, shown in the second chip.
  final int newUpdates;

  final ValueChanged<ClassesFilter> onSelected;

  /// Height of a chip.
  static const chipHeight = 32.0;

  /// Gap between the chips (Figma gap 10).
  static const chipGap = 10.0;

  /// Space between a chip's edge and its label.
  static const labelPadding = AppSpacing.xs;

  /// The key of the chip for [filter].
  static ValueKey<String> chipKey(ClassesFilter filter) =>
      ValueKey('classes-filter-${filter.name}');

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The bar is 48 high with 12 on each side: 8 above and below the chips.
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: _FilterChip(
              key: chipKey(ClassesFilter.all),
              label: 'All',
              selected: selected == ClassesFilter.all,
              onTap: () => onSelected(ClassesFilter.all),
            ),
          ),
          const SizedBox(width: chipGap),
          Expanded(
            child: _FilterChip(
              key: chipKey(ClassesFilter.newUpdates),
              label: 'New updates ($newUpdates)',
              selected: selected == ClassesFilter.newUpdates,
              onTap: () => onSelected(ClassesFilter.newUpdates),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: ClassesFilterBar.chipHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: ClassesFilterBar.labelPadding,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.grey200 : null,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.b2.copyWith(
              color: selected ? colors.textPrimary : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
