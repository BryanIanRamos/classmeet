import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/quiz.dart';
import 'play_hub_mode_card.dart';

/// A card under "Choose your quiz type" (D-37): Standard (Classic), and the
/// game modes alone or with friends.
enum PlayHubChoice {
  standard(
    'Standard',
    'Pick a question type',
    AppIcons.bookOpen,
    GameGroup.classic,
    AppImages.playTypeStandard,
  ),
  solo(
    'Solo Quiz Game',
    'Boss Fight, Reviewer Quest',
    AppIcons.swords,
    GameGroup.solo,
    AppImages.playTypeSolo,
  ),
  friends(
    'With Friends Quiz Game',
    'Race, battle or board game',
    AppIcons.users,
    GameGroup.friends,
    AppImages.playTypeFriends,
  );

  const PlayHubChoice(
    this.label,
    this.caption,
    this.icon,
    this.group,
    this.art,
  );

  final String label;
  final String caption;
  final IconData icon;
  final GameGroup group;

  /// Frame 122's card art, cut to sit in the card's corner at its own size
  /// whatever the card's size: the books, the notes, the controller.
  final AppImage art;
}

/// "Choose your quiz type" on the Play hub (D-37, in place of frame 122's
/// 2×2 game modes): "Classic" over the Standard card, full width, then "Game
/// mode" over Solo Quiz Game and With Friends Quiz Game side by side (8
/// apart, as frame 122's cards, both as tall as the taller).
///
/// [onSelect] gets the tapped card; null makes every card static.
class PlayHubQuizTypes extends StatelessWidget {
  const PlayHubQuizTypes({super.key, required this.onSelect});

  final ValueChanged<PlayHubChoice>? onSelect;

  static const classicLabel = 'Classic';
  static const gameModeLabel = 'Game mode';

  /// Space under a group's label.
  static const labelGap = AppSpacing.xs;

  /// Space between the groups (frame 122's row gap).
  static const groupGap = AppSpacing.md;

  /// Space between the two game mode cards (spec "Frame 1157": gap 8).
  static const columnGap = AppSpacing.xs;

  /// The key of [choice]'s card, for tests and for scrolling to it.
  static Key cardKey(PlayHubChoice choice) =>
      ValueKey('play-hub-type-${choice.name}');

  @override
  Widget build(BuildContext context) {
    final select = onSelect;
    Widget card(PlayHubChoice choice) => PlayHubModeCard(
      key: cardKey(choice),
      icon: choice.icon,
      label: choice.label,
      caption: choice.caption,
      art: choice.art,
      artFit: BoxFit.none,
      artAlignment: Alignment.bottomRight,
      onTap: select == null ? null : () => select(choice),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _GroupLabel(classicLabel),
        const SizedBox(height: labelGap),
        card(PlayHubChoice.standard),
        const SizedBox(height: groupGap),
        const _GroupLabel(gameModeLabel),
        const SizedBox(height: labelGap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: card(PlayHubChoice.solo)),
              const SizedBox(width: columnGap),
              Expanded(child: card(PlayHubChoice.friends)),
            ],
          ),
        ),
      ],
    );
  }
}

/// A group's name above its cards: B3 Grey-500, as the setup's labels.
class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.b3.copyWith(color: context.colors.textSecondary),
      ),
    );
  }
}
