import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';

/// The deck heading of the Flashcards screen (spec CS6 "Deck heading",
/// 380×77): a Sage-100 tile with the open book beside the deck [title] (S1),
/// then "CARD 1 OF 24" (C2 Plume) with the deck's [topic] at the right (C1
/// grey), then the deck progress: a 5-tall Sage-500 bar on Sage-100 filled to
/// the card shown. [index] counts from 0.
class FlashcardDeckHeading extends StatelessWidget {
  const FlashcardDeckHeading({
    super.key,
    required this.title,
    required this.topic,
    required this.index,
    required this.count,
  }) : assert(count > 0 && index >= 0 && index < count);

  final String title;
  final String topic;
  final int index;
  final int count;

  /// "CARD 1 OF 24".
  static String positionLabel(int index, int count) =>
      'CARD ${index + 1} OF $count';

  /// The book tile: 38 square, r10, with a 19 icon.
  static const symbolSize = 38.0;
  static const symbolRadius = 10.0;
  static const symbolIconSize = 19.0;

  /// Gap between the tile and the title.
  static const symbolGap = 10.0;

  /// Gap between the three rows.
  static const rowGap = 9.0;

  /// Height of the progress bar.
  static const progressHeight = 5.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final position = positionLabel(index, count);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: symbolSize,
              height: symbolSize,
              decoration: BoxDecoration(
                color: AppColors.sage100,
                borderRadius: BorderRadius.circular(symbolRadius),
              ),
              alignment: Alignment.center,
              child: Icon(
                AppIcons.bookOpen,
                size: symbolIconSize,
                color: colors.iconAccent,
              ),
            ),
            const SizedBox(width: symbolGap),
            Expanded(
              child: Text(
                title,
                style: AppTypography.s1.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: rowGap),
        Row(
          children: [
            Text(
              position,
              style: AppTypography.c2.copyWith(color: colors.textAccent),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                topic,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: rowGap),
        AppProgressBar(
          value: (index + 1) / count,
          height: progressHeight,
          trackColor: AppColors.sage100,
          semanticLabel: position,
        ),
      ],
    );
  }
}
