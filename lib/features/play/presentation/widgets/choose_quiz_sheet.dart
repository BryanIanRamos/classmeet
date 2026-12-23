import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/quiz.dart';
import 'play_hub_quiz_row.dart';

/// What [ChooseQuizSheet] pops with: the chosen quiz, or a null quiz for
/// "Create a quiz". Closing the sheet pops with no pick at all.
typedef QuizPick = ({Quiz? quiz});

/// Asks which of [quizzes] to play in [mode] (D-39); null when the sheet
/// is closed without a choice.
Future<QuizPick?> showChooseQuizSheet(
  BuildContext context, {
  required List<Quiz> quizzes,
  required GameMode mode,
}) => showAppSheet<QuizPick>(
  context,
  builder: (_) => ChooseQuizSheet(quizzes: quizzes, mode: mode),
);

/// "Choose a quiz" (D-39, no Figma frame), the sheet the Play hub opens
/// before a game: every quiz of the student in the order given (newest
/// first), as the rows of "My quizzes", with "Create a quiz" pinned under
/// them. A long list scrolls.
class ChooseQuizSheet extends StatelessWidget {
  const ChooseQuizSheet({super.key, required this.quizzes, required this.mode});

  final List<Quiz> quizzes;

  /// The game the quiz is for, named under the title.
  final GameMode mode;

  static const title = 'Choose a quiz';
  static const createLabel = 'Create a quiz';

  /// "Pick one of your quizzes to play in Boss Fight."
  static String captionOf(GameMode mode) =>
      'Pick one of your quizzes to play in ${mode.label}.';

  static Key rowKey(String quizId) => ValueKey('choose-quiz-$quizId');

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: title,
      onClose: () => Navigator.pop(context),
      footer: AppButton(
        label: createLabel,
        style: AppButtonStyle.outline,
        expand: true,
        onPressed: () => Navigator.pop<QuizPick>(context, (quiz: null)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            captionOf(mode),
            style: AppTypography.b3.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final (index, quiz) in quizzes.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.xs),
            PlayHubQuizRow(
              key: rowKey(quiz.id),
              quiz: quiz,
              onTap: () => Navigator.pop<QuizPick>(context, (quiz: quiz)),
            ),
          ],
        ],
      ),
    );
  }
}
