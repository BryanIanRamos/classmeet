import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/flashcard.dart';
import 'flashcard_side.dart';

/// The card stack of the Flashcards screen (spec CS6/CS7 "Card stack",
/// 380×390 at 428): the face of [card] on its [side] over two sheets that
/// peek out under it, a Sage-100 one (inset 10 a side, 11 lower) and a
/// Grey-50 one (inset 20, 22 lower), both with a Grey-300 border.
///
/// The face (r24, shadow 100, padding 22/28 inside a 1 border) holds the
/// side's pill at the top, the question or answer (32/40 Regular) with its
/// hint or explanation (B1) in the middle, and the flip prompt at the bottom.
/// It is 362 tall and grows when its text needs more room (large text).
///
/// [turn] draws the flip (FF1/FF2, Figma smart animate): at 0 the face lies
/// flat; towards 1 it narrows to a 10-wide Sage-500 strip with r5 while its
/// content fades out. A tap anywhere on the face calls [onTap].
class FlashcardStack extends StatelessWidget {
  const FlashcardStack({
    super.key,
    required this.card,
    required this.side,
    this.turn = 0,
    this.onTap,
  });

  final Flashcard card;
  final FlashcardSide side;

  /// How far the card has turned towards its edge: 0 flat, 1 edge-on.
  final double turn;
  final VoidCallback? onTap;

  /// Height of the face as drawn (with its border).
  static const faceHeight = 362.0;

  /// Width of the face seen edge-on (FF1/FF2).
  static const edgeWidth = 10.0;

  /// Corner radius of the face edge-on.
  static const edgeRadius = 5.0;

  /// The sheets under the face: side inset and how far lower they sit.
  static const upperInset = 10.0;
  static const upperDrop = 11.0;
  static const lowerInset = AppSpacing.lg;
  static const lowerDrop = 22.0;

  /// The stack is 390 tall: 28 under the face.
  static const stackBottom = 28.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: stackBottom),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            left: lowerInset,
            right: lowerInset,
            top: lowerDrop,
            bottom: -lowerDrop,
            child: _Sheet(color: AppColors.grey50),
          ),
          const Positioned(
            left: upperInset,
            right: upperInset,
            top: upperDrop,
            bottom: -upperDrop,
            child: _Sheet(color: AppColors.sage100),
          ),
          GestureDetector(
            key: const ValueKey('flashcard-face'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: _Face(card: card, side: side, turn: turn.clamp(0.0, 1.0)),
          ),
        ],
      ),
    );
  }
}

/// A sheet of the stack under the face.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: AppColors.grey300),
      borderRadius: BorderRadius.circular(AppRadii.xl),
    ),
  );
}

/// The face: a shell (fill, border, radius, shadow) that narrows with [turn],
/// and the content over it, which sets the face's height.
class _Face extends StatelessWidget {
  const _Face({required this.card, required this.side, required this.turn});

  final Flashcard card;
  final FlashcardSide side;
  final double turn;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inset = (width - FlashcardStack.edgeWidth) / 2 * turn;
        final narrowed = width <= 0
            ? 1.0
            : lerpDouble(1, FlashcardStack.edgeWidth / width, turn)!;
        return Stack(
          children: [
            Positioned(
              left: inset,
              right: inset,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(side.fill, FlashcardSide.edgeColor, turn),
                  border: Border.all(
                    color: Color.lerp(
                      side.border,
                      FlashcardSide.edgeColor,
                      turn,
                    )!,
                  ),
                  borderRadius: BorderRadius.circular(
                    lerpDouble(AppRadii.xl, FlashcardStack.edgeRadius, turn)!,
                  ),
                  boxShadow: AppShadows.s100,
                ),
              ),
            ),
            Opacity(
              opacity: 1 - turn,
              child: Transform.scale(
                scaleX: narrowed,
                child: _FaceContent(card: card, side: side),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The pill, the text and the flip prompt, spread over the face's height.
class _FaceContent extends StatelessWidget {
  const _FaceContent({required this.card, required this.side});

  final Flashcard card;
  final FlashcardSide side;

  /// Padding inside the face's 1 border: 22 top and bottom, 28 at the sides.
  static const padding = EdgeInsets.symmetric(vertical: 23, horizontal: 29);

  /// The pill: 26 tall, padding 5/10, r12.
  static const tagPadding = EdgeInsets.symmetric(vertical: 5, horizontal: 10);

  /// Gap between the main text and its hint or explanation.
  static const textGap = AppSpacing.sm;

  /// The flip icon and its gap to the prompt.
  static const promptIconSize = 20.0;
  static const promptGap = 7.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final main = side == FlashcardSide.question ? card.question : card.answer;
    final detail = side == FlashcardSide.question
        ? card.hint
        : card.explanation;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: FlashcardStack.faceHeight),
      child: IntrinsicHeight(
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: side.tagFill,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Padding(
                  padding: tagPadding,
                  child: Text(
                    side.tag,
                    style: AppTypography.c2.copyWith(
                      color: side.tagText(colors),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      main,
                      key: const ValueKey('flashcard-text'),
                      textAlign: TextAlign.center,
                      style: AppTypography.h3Regular.copyWith(
                        color: side.text(colors),
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: textGap),
                      Text(
                        detail,
                        key: const ValueKey('flashcard-detail'),
                        textAlign: TextAlign.center,
                        style: AppTypography.b1.copyWith(
                          color: side.detail(colors),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    AppIcons.flipVertical2,
                    size: promptIconSize,
                    color: side.icon(colors),
                  ),
                  const SizedBox(width: promptGap),
                  Flexible(
                    child: Text(
                      side.prompt,
                      textAlign: TextAlign.center,
                      style: AppTypography.b3.copyWith(
                        color: side.text(colors),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
