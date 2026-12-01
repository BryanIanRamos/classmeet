import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/reader.dart';
import '../../application/listen_controller.dart';

/// "Playback speed" and its four chips (frame 89, "Frame 1155"): 0.75x, 1x,
/// 1.25x and 1.5x, the chosen one filled Sage-500 (the neutral choice chip).
///
/// The spec has 12 around the block, a 36 high row for the B4 label and a 36
/// high row of chips that share the width, 16 apart. A narrow screen (360)
/// cannot hold four chips, whose labels need their full width, 16 apart and
/// 12 in from the sides, so the gaps shrink to [narrowGap], and then the
/// sides to [narrowInset]. When even that is too little (a large text scale),
/// the chips take the width of their labels and wrap to a second row.
class ListenSpeedChips extends ConsumerWidget {
  const ListenSpeedChips({super.key, required this.materialId});

  final String materialId;

  /// Space around the block (spec 89: 12).
  static const inset = AppSpacing.sm;

  /// Height of the label row and of the chip row (spec 89: 36).
  static const rowHeight = 36.0;

  /// Space between two chips (spec 89: 16).
  static const gap = AppSpacing.md;

  /// Space between two chips on a narrow screen.
  static const narrowGap = AppSpacing.xs;

  /// Space at the sides on a narrow screen.
  static const narrowInset = AppSpacing.xxs;

  /// The sides, gap pairs tried in turn, as `(inset, gap)`.
  static const _spacings = [
    (inset, gap),
    (inset, narrowGap),
    (narrowInset, narrowGap),
  ];

  /// Room a chip needs: its widest label, the chip's padding on both sides and
  /// a pixel against rounding.
  static double chipWidth(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (final speed in PlaybackSpeed.values) {
      final painter = TextPainter(
        text: TextSpan(
          text: speed.label,
          style: AppChipStyle.neutral.textStyle,
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return widest + 2 * AppChipStyle.neutral.padding + 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = listenControllerProvider(materialId);
    final speed = ref.watch(provider.select((s) => s.speed));
    final controller = ref.read(provider.notifier);
    final needed = chipWidth(context);
    final count = PlaybackSpeed.values.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        var side = inset;
        double? between;
        for (final (candidateInset, candidateGap) in _spacings) {
          final room = width - 2 * candidateInset - (count - 1) * candidateGap;
          if (room / count >= needed) {
            side = candidateInset;
            between = candidateGap;
            break;
          }
        }
        final chips = [
          for (final option in PlaybackSpeed.values)
            AppChip.choice(
              key: ValueKey('listen-speed-${option.name}'),
              label: option.label,
              selected: option == speed,
              style: AppChipStyle.neutral,
              onSelected: (_) => controller.setSpeed(option),
            ),
        ];
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: side, vertical: inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: rowHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Playback speed',
                    style: AppTypography.b4.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (between case final between?)
                SizedBox(
                  height: rowHeight,
                  child: Row(
                    children: [
                      for (var i = 0; i < chips.length; i++) ...[
                        if (i > 0) SizedBox(width: between),
                        Expanded(child: chips[i]),
                      ],
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: narrowGap,
                  runSpacing: narrowGap,
                  children: chips,
                ),
            ],
          ),
        );
      },
    );
  }
}
