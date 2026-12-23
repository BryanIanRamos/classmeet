import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';

/// The two faces of a flashcard (CS6 question, CS7 answer), with each face's
/// copy and colours in one table. Text and icon colours come from the colour
/// roles: dark accent text on the white question, white text on the Plume
/// answer.
enum FlashcardSide {
  /// CS6: white face with a Sage-500 border, Sage-100 "QUESTION" pill;
  /// the grey "Recall first" note under the card.
  question(
    tag: 'QUESTION',
    prompt: 'Tap to reveal answer',
    actionLabel: 'Show answer',
    fill: AppColors.white,
    border: AppColors.sage500,
    tagFill: AppColors.sage100,
    noteFill: AppColors.grey50,
  ),

  /// CS7: Plume-500 face, Sage-500 "ANSWER" pill; the Sage-100 "Quick
  /// example" note.
  answer(
    tag: 'ANSWER',
    prompt: 'Tap to see question',
    actionLabel: 'Show question',
    fill: AppColors.plume500,
    border: AppColors.plume500,
    tagFill: AppColors.sage500,
    noteFill: AppColors.sage100,
  );

  const FlashcardSide({
    required this.tag,
    required this.prompt,
    required this.actionLabel,
    required this.fill,
    required this.border,
    required this.tagFill,
    required this.noteFill,
  });

  /// The pill at the top of the face.
  final String tag;

  /// The line at the bottom of the face, after the flip icon.
  final String prompt;

  /// The button under the deck, which turns the card to the other side.
  final String actionLabel;

  final Color fill;
  final Color border;
  final Color tagFill;
  final Color noteFill;

  /// The colour of the face mid-flip (FF1/FF2): the card seen edge-on is a
  /// Sage-500 strip.
  static const edgeColor = AppColors.sage500;

  /// The side the card turns to.
  FlashcardSide get other => this == question ? answer : question;

  /// The pill's text: Plume on the question, white on the answer.
  Color tagText(AppSemanticColors colors) =>
      this == question ? colors.textAccent : colors.textPrimaryWhite;

  /// The question or the answer, and the flip prompt.
  Color text(AppSemanticColors colors) =>
      this == question ? colors.textAccent : colors.textPrimaryWhite;

  /// The hint under the question (grey) or the explanation under the answer.
  Color detail(AppSemanticColors colors) =>
      this == question ? colors.textSecondary : colors.textPrimaryWhite;

  /// The flip icon.
  Color icon(AppSemanticColors colors) =>
      this == question ? colors.iconAccent : colors.iconWhite;
}
