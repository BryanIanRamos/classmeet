import 'package:flutter/material.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/quiz.dart';
import 'play_hub_mode_card.dart';

/// The four game modes of the Play hub (frame 122, "Frame 1193"): two rows of
/// two [PlayHubModeCard]s, in the order of [modes] (Standard and Streak Run,
/// then Reviewer Quest and Quiz Battle). Boss Fight (D-31) is not in the
/// frame; it is picked on the quiz setup.
///
/// 394×218 on the 428 frame: the cards of a row share the width, 8 apart, and
/// the rows are 16 apart. Both cards of a row take the height of the taller
/// one, so a caption that wraps at a large text size does not leave its
/// neighbour short.
///
/// [onSelect] gets the tapped mode; null makes every card static (the page
/// does not know yet which quiz to play). [art] holds the card art by mode,
/// the design's ([designArt]) by default.
class PlayHubModeGrid extends StatelessWidget {
  const PlayHubModeGrid({
    super.key,
    required this.onSelect,
    this.art = designArt,
  });

  /// The card art of each mode in frame 122 (1.8).
  static const designArt = {
    GameMode.standard: AppImages.playModeStandard,
    GameMode.streakRun: AppImages.playModeStreakRun,
    GameMode.reviewerQuest: AppImages.playModeReviewerQuest,
    GameMode.quizBattle: AppImages.playModeQuizBattle,
  };

  /// The modes of frame 122, in its order.
  static const modes = [
    GameMode.standard,
    GameMode.streakRun,
    GameMode.reviewerQuest,
    GameMode.quizBattle,
  ];

  final ValueChanged<GameMode>? onSelect;

  /// Card art by mode; a mode without an entry shows the plain card.
  final Map<GameMode, AppImage> art;

  /// Cards per row.
  static const columns = 2;

  /// Space between the cards of a row (spec "Frame 1157": gap 8).
  static const columnGap = AppSpacing.xs;

  /// Space between the rows (spec "Frame 1193": gap 16).
  static const rowGap = AppSpacing.md;

  /// The key of the card of [mode], for tests and for scrolling to it.
  static Key cardKey(GameMode mode) => ValueKey('play-hub-mode-${mode.name}');

  @override
  Widget build(BuildContext context) {
    final select = onSelect;
    Widget cell(GameMode mode) => Expanded(
      child: PlayHubModeCard(
        key: cardKey(mode),
        mode: mode,
        art: art[mode],
        onTap: select == null ? null : () => select(mode),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < modes.length; start += columns) ...[
          if (start > 0) const SizedBox(height: rowGap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + columns; i++) ...[
                  if (i > start) const SizedBox(width: columnGap),
                  // A short last row keeps the cards' width.
                  if (i < modes.length)
                    cell(modes[i])
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
