import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/material.dart';
import 'materials_format.dart';

/// The four tool tiles under "Browse by tool" (frame 92): Reviewers, Quizzes,
/// Flashcards and Mind maps, side by side with 8 between them. [counts] holds
/// how many items there are of each kind; a kind it lacks counts 0.
class MaterialsToolTiles extends StatelessWidget {
  const MaterialsToolTiles({
    super.key,
    required this.counts,
    required this.onTap,
  });

  final Map<MaterialKind, int> counts;

  /// Called with the tapped tile's kind.
  final ValueChanged<MaterialKind> onTap;

  /// Space between two tiles (spec 92, "Frame 1157": gap 8).
  static const gap = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    const kinds = MaterialKind.values;
    return Row(
      children: [
        for (var i = 0; i < kinds.length; i++) ...[
          if (i > 0) const SizedBox(width: gap),
          Expanded(
            child: MaterialsToolTile(
              kind: kinds[i],
              count: counts[kinds[i]] ?? 0,
              onTap: () => onTap(kinds[i]),
            ),
          ),
        ],
      ],
    );
  }
}

/// One tool tile: the tool's icon (24, Plume-500), its name (C2, Plume-500)
/// and its count (C3, grey-500) in a Grey-50 card with a Grey-300 border and
/// radius 16, 101 tall on the 428 frame (spec 92, "Frame 1150").
///
/// Figma pads the tile 16 and lets the longest names ("Flashcards", "Mind
/// maps", 63 wide) run 4 into the right padding of a 92.5 wide tile. Here the
/// left padding stays 16 and the right one is 4, so those names fit at 428.
/// Phones narrower than about 400 dp get a tile too small for even that: the
/// left padding drops to 8, and a line that is still too wide shrinks to fit
/// rather than overflowing or ending in an ellipsis.
class MaterialsToolTile extends StatelessWidget {
  const MaterialsToolTile({
    super.key,
    required this.kind,
    required this.count,
    required this.onTap,
  });

  final MaterialKind kind;
  final int count;
  final VoidCallback onTap;

  /// Size of the tool icon (spec 92).
  static const iconSize = 24.0;

  /// Space under the icon (spec 92, "Frame 1154": gap 8).
  static const _iconGap = AppSpacing.xs;

  /// Space between the name and the count (spec 92, "Frame 1161": gap 5).
  static const _labelGap = 5.0;

  /// Line heights of the name (C2, 12/16) and the count (C3, 10/14), kept
  /// whatever a line shrinks to, so the tiles stay level.
  static const _nameHeight = 16.0;
  static const _countHeight = 14.0;

  /// Tiles narrower than this take the compact left padding.
  static const _compactBelow = 88.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final countText = toolCountLabel(kind, count);
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < _compactBelow;
        return AppCard(
          onTap: onTap,
          semanticLabel: '${kind.label}, $countText',
          padding: EdgeInsets.fromLTRB(
            compact ? AppSpacing.xs : AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xxs,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(toolIcon(kind), size: iconSize, color: colors.iconAccent),
              const SizedBox(height: _iconGap),
              _OneLine(
                text: kind.label,
                height: _nameHeight,
                style: AppTypography.c2.copyWith(color: colors.textAccent),
              ),
              const SizedBox(height: _labelGap),
              _OneLine(
                text: countText,
                height: _countHeight,
                style: AppTypography.c3.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A single line of text, [height] tall, that shrinks to the width it is
/// given.
class _OneLine extends StatelessWidget {
  const _OneLine({
    required this.text,
    required this.style,
    required this.height,
  });

  final String text;
  final TextStyle style;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      ),
    );
  }
}
