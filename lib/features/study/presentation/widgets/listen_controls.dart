import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../application/listen_controller.dart';
import 'listen_play_button.dart';

/// "02:18": minutes and seconds of [time], two digits each, the seconds
/// rounded down. The minutes go past 59 instead of turning into hours.
String formatPlaybackTime(Duration time) {
  final seconds = time.inSeconds;
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// The scrubber of Listen mode (frame 89, "Frame 1147"): the 8 high progress
/// bar (Sage-500 on Sage-100) over the position and the length of the audio
/// in C3 Sage-700 ("02:18" at the left, "06:24" at the right).
///
/// Tap or drag anywhere on the bar and the times to move the audio there: the
/// block is 42 high (4 above and below, the bar framed 4 above and below, 4
/// between the bar and the times), the bar's touch area as the spec lays it
/// out. For screen readers it is one adjustable value ("02:18 of 06:24");
/// increasing or decreasing it moves the audio by [seekStep].
class ListenProgress extends ConsumerWidget {
  const ListenProgress({super.key, required this.materialId});

  final String materialId;

  /// How far a screen reader's increase or decrease moves the audio.
  static const seekStep = Duration(seconds: 10);

  /// Space above the bar's frame, and below the times (spec 89: 4).
  static const blockPadding = AppSpacing.xxs;

  /// Space above and below the bar itself, inside its frame (spec 89: 4).
  static const barPadding = AppSpacing.xxs;

  /// Space between the bar's frame and the times (spec 89: 4).
  static const timesGap = AppSpacing.xxs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = listenControllerProvider(materialId);
    final position = ref.watch(provider.select((s) => s.position));
    final total = ref.watch(provider.select((s) => s.total));
    final fraction = ref.watch(provider.select((s) => s.fraction));
    final controller = ref.read(provider.notifier);
    final style = AppTypography.c3.copyWith(color: AppColors.sage700);
    Duration held(Duration to) => to < Duration.zero
        ? Duration.zero
        : to > total
        ? total
        : to;
    return Semantics(
      slider: true,
      label: 'Playback position',
      value: '${formatPlaybackTime(position)} of ${formatPlaybackTime(total)}',
      increasedValue: formatPlaybackTime(held(position + seekStep)),
      decreasedValue: formatPlaybackTime(held(position - seekStep)),
      onIncrease: () => controller.seek(position + seekStep),
      onDecrease: () => controller.seek(position - seekStep),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          void seekTo(double x) {
            final share = (x / constraints.maxWidth).clamp(0.0, 1.0);
            controller.seek(total * share);
          }

          return GestureDetector(
            key: const ValueKey('listen-progress'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => seekTo(details.localPosition.dx),
            onHorizontalDragStart: (details) =>
                seekTo(details.localPosition.dx),
            onHorizontalDragUpdate: (details) =>
                seekTo(details.localPosition.dx),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: blockPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: barPadding),
                    child: AppProgressBar(
                      value: fraction,
                      flatFill: true,
                      trackColor: AppColors.sage100,
                    ),
                  ),
                  const SizedBox(height: timesGap),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(formatPlaybackTime(position), style: style),
                      Text(formatPlaybackTime(total), style: style),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Skip back, Play / Pause and skip forward (frame 89, "Frame 1247"): the 24
/// skip icons in Sage-500 and the 53 round [ListenPlayButton] between them,
/// 24 apart.
///
/// The skip icons are 48 wide buttons, so they are easy to hit; with the
/// [buttonGap] between the buttons the icons are the 24 from the play button
/// that the spec has. Skip back is off at the start of the audio and skip
/// forward at its end.
class ListenControls extends ConsumerWidget {
  const ListenControls({super.key, required this.materialId});

  final String materialId;

  /// Space between a skip button and the play button: the spec's 24 between
  /// the icons, less the 12 of a skip button's width around its 24 icon.
  static const buttonGap = AppSpacing.sm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = listenControllerProvider(materialId);
    final (:playing, :canSkipBack, :canSkipForward) = ref.watch(
      provider.select(
        (s) => (
          playing: s.playing,
          canSkipBack: s.position > Duration.zero,
          canSkipForward: !s.atEnd,
        ),
      ),
    );
    final controller = ref.read(provider.notifier);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AppButton.icon(
          key: const ValueKey('listen-skip-back'),
          icon: AppIcons.skipBack,
          semanticLabel: 'Previous sentence',
          style: AppButtonStyle.clear,
          onPressed: canSkipBack ? controller.skipBack : null,
        ),
        const SizedBox(width: buttonGap),
        ListenPlayButton(
          key: const ValueKey('listen-play'),
          playing: playing,
          onPressed: controller.togglePlaying,
        ),
        const SizedBox(width: buttonGap),
        AppButton.icon(
          key: const ValueKey('listen-skip-forward'),
          icon: AppIcons.skipForward,
          semanticLabel: 'Next sentence',
          style: AppButtonStyle.clear,
          onPressed: canSkipForward ? controller.skipForward : null,
        ),
      ],
    );
  }
}
