import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/selection/app_chip.dart';

/// The class chips under the summary (frame 127, "Frame 22"): All and one
/// chip per class, the chosen one filled Sage-500 (the neutral choice chip).
/// The spec has four chips, 36 high, that share the width, 16 apart.
///
/// A class code needs its full width, so where an equal share is too narrow
/// (more classes, a narrow screen (360) or large text) the chips are 8 apart
/// and share the width in proportion to their labels. If even that is too
/// wide, they keep the width of their labels and the row scrolls sideways.
class MistakeClassFilter extends StatelessWidget {
  const MistakeClassFilter({
    super.key,
    required this.classCodes,
    required this.selected,
    required this.onSelected,
  });

  /// The classes with chips, in order. "All" comes first and is not one.
  final List<String> classCodes;

  /// The chosen class; null is All.
  final String? selected;

  /// Called with the class of the chip tapped, null for All.
  final ValueChanged<String?> onSelected;

  static const allLabel = 'All';

  /// Height of the row (spec 127: 36, the neutral chip's).
  static final height = AppChipStyle.neutral.height;

  /// Space between two chips that share the width equally (spec 127: 16).
  static const gap = AppSpacing.md;

  /// Space between two chips sized by their labels.
  static const narrowGap = AppSpacing.xs;

  /// Room, in dp, kept spare when checking that the labels fit, so a label is
  /// never a hair short of its room.
  static const _slack = 1.0;

  /// Flex is a whole number: the label widths are scaled up before they are
  /// rounded into flex factors.
  static const _flexScale = 1000;

  /// The key of the chip of [classCode], or of All when null.
  static Key chipKey(String? classCode) =>
      ValueKey('mistake-class-${classCode ?? 'all'}');

  /// Room a chip needs for [label]: the label and the chip's padding on both
  /// sides.
  static double chipWidth(BuildContext context, String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: AppChipStyle.neutral.textStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + 2 * AppChipStyle.neutral.padding;
  }

  @override
  Widget build(BuildContext context) {
    final codes = <String?>[null, ...classCodes];
    final chips = [
      for (final code in codes)
        AppChip.choice(
          key: chipKey(code),
          label: code ?? allLabel,
          selected: code == selected,
          style: AppChipStyle.neutral,
          onSelected: (_) => onSelected(code),
        ),
    ];
    final widths = [
      for (final code in codes) chipWidth(context, code ?? allLabel),
    ];
    final widest = widths.reduce(math.max);
    final total = widths.fold(0.0, (sum, width) => sum + width);
    final count = chips.length;
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.maxWidth;
          if ((room - (count - 1) * gap) / count >= widest) {
            return _row(chips, gap: gap);
          }
          if (total + (count - 1) * narrowGap + _slack <= room) {
            return _row(
              chips,
              gap: narrowGap,
              // Proportional to the labels.
              flexes: [
                for (final width in widths) (width * _flexScale).round(),
              ],
            );
          }
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(width: narrowGap),
                  chips[i],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// The chips side by side across the whole width, [gap] apart: equal, or
  /// weighted by [flexes].
  static Widget _row(
    List<Widget> chips, {
    required double gap,
    List<int>? flexes,
  }) {
    return Row(
      children: [
        for (var i = 0; i < chips.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(flex: flexes?[i] ?? 1, child: chips[i]),
        ],
      ],
    );
  }
}
