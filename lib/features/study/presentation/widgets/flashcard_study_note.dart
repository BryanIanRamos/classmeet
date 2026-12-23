import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The note under the flashcard (spec CS6/CS7 "Study note", 380×65): a
/// [title] (C2 Plume) over a [body] (B3), padding 12/14 inside a 1 Grey-300
/// border, r12, on [fill]: Grey-50 for "Recall first" under the question,
/// Sage-100 for "Quick example" under the answer.
class FlashcardStudyNote extends StatelessWidget {
  const FlashcardStudyNote({
    super.key,
    required this.title,
    required this.body,
    required this.fill,
  });

  final String title;
  final String body;
  final Color fill;

  static const padding = EdgeInsets.symmetric(vertical: 12, horizontal: 14);

  /// Gap between the title and the body.
  static const titleGap = 3.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: AppColors.grey300),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppTypography.c2.copyWith(color: colors.textAccent),
          ),
          const SizedBox(height: titleGap),
          Text(
            body,
            style: AppTypography.b3.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}
