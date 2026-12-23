import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/comment.dart';
import 'mistake_class_filter.dart';

/// The filter chips of the discussion sheet (frame 128, "Frame 22"): All, Most
/// helpful and From creator, the chosen one filled Sage-500 and the others
/// white with a Grey-200 outline (the neutral choice chips), 36 high, sharing
/// the width equally, 16 apart.
///
/// Three equal chips with their labels whole need a little more than the
/// design's 112.67 each ("From creator" is 86 wide, with the chip's 16 on
/// both sides), so where 16 apart is too wide for that the chips are 8 apart
/// (still equal: 428 wide, which is the design's size). Beyond that the row is
/// the Mistake Bank's ([MistakeClassFilter], spec 127: the same chips, height
/// and gap), with the filters' labels in place of the class codes: the widths
/// follow the labels (a narrow screen or a large text size), and last of all
/// the row scrolls sideways.
class DiscussionFilterChips extends StatelessWidget {
  const DiscussionFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  /// The chosen chip.
  final CommentFilter selected;

  /// Called with the chip tapped; tapping the chosen one does nothing.
  final ValueChanged<CommentFilter> onSelected;

  /// Room, in dp, kept spare when checking that the labels fit, so a label is
  /// never a hair short of its room.
  static const _slack = 1.0;

  /// The chips after All: the labels the row is given as its "classes".
  static final _others = [
    for (final filter in CommentFilter.values)
      if (filter != CommentFilter.all) filter,
  ];

  @override
  Widget build(BuildContext context) {
    const filters = CommentFilter.values;
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = filters.length;
        final widest = filters
            .map((f) => MistakeClassFilter.chipWidth(context, f.label))
            .reduce(math.max);
        double share(double gap) =>
            (constraints.maxWidth - (count - 1) * gap) / count;
        if (share(MistakeClassFilter.gap) < widest + _slack &&
            share(MistakeClassFilter.narrowGap) >= widest + _slack) {
          return SizedBox(
            height: MistakeClassFilter.height,
            child: Row(
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0)
                    const SizedBox(width: MistakeClassFilter.narrowGap),
                  Expanded(
                    child: AppChip.choice(
                      label: filters[i].label,
                      selected: filters[i] == selected,
                      style: AppChipStyle.neutral,
                      onSelected: (_) => onSelected(filters[i]),
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        return MistakeClassFilter(
          classCodes: [for (final filter in _others) filter.label],
          selected: selected == CommentFilter.all ? null : selected.label,
          onSelected: (label) => onSelected(
            _others.where((filter) => filter.label == label).firstOrNull ??
                CommentFilter.all,
          ),
        );
      },
    );
  }
}
