import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/quiz.dart';
import '../../application/play_providers.dart';
import 'play_hub_quiz_types.dart';
import 'quiz_mode_row.dart' show gameModeIcon;

/// Standard's question types (D-37), the sheet the hub's Standard card
/// opens for the quiz [quizId]: pops with the chosen [QuizFormat].
Future<QuizFormat?> showQuizFormatSheet(
  BuildContext context, {
  required String quizId,
}) => showAppSheet<QuizFormat>(
  context,
  builder: (_) => QuizFormatSheet(quizId: quizId),
);

/// The games of the hub's Solo Quiz Game or With Friends Quiz Game card
/// (D-37): pops with the chosen [GameMode].
Future<GameMode?> showGameGroupSheet(BuildContext context, GameGroup group) =>
    showAppSheet<GameMode>(
      context,
      builder: (_) => GameGroupSheet(group: group),
    );

/// "Standard": a row per question type with how many of the quiz's
/// questions it asks ("20 questions"); a type it can't ask stays, static,
/// with "None in this quiz". Counts show once the questions are in.
class QuizFormatSheet extends ConsumerWidget {
  const QuizFormatSheet({super.key, required this.quizId});

  final String quizId;

  static const title = 'Standard';
  static const noneLabel = 'None in this quiz';

  static IconData iconOf(QuizFormat format) => switch (format) {
    QuizFormat.trueOrFalse => AppIcons.circleCheck,
    QuizFormat.multipleChoice => AppIcons.listFilter,
    QuizFormat.identification => AppIcons.penLine,
    QuizFormat.all => AppIcons.shuffle,
  };

  /// "20 questions", "1 question", [noneLabel]; null before the count.
  static String? countLabelOf(int? count) => switch (count) {
    null => null,
    0 => noneLabel,
    final n => countNoun(n, 'question'),
  };

  static Key rowKey(QuizFormat format) =>
      ValueKey('quiz-format-sheet-${format.name}');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(quizFormatCountsProvider(quizId)).value;
    return _ChoiceSheet(
      title: title,
      rows: [
        for (final format in QuizFormat.values)
          AppListRow(
            key: rowKey(format),
            title: format.label,
            subtitle: countLabelOf(counts?[format]),
            leadingIcon: iconOf(format),
            leadingTint: AppColors.sage50,
            showChevron: counts?[format] != 0,
            onTap: counts?[format] == 0
                ? null
                : () => Navigator.pop(context, format),
          ),
      ],
    );
  }
}

/// A group's games: each mode's icon, name and long caption.
class GameGroupSheet extends StatelessWidget {
  const GameGroupSheet({super.key, required this.group});

  final GameGroup group;

  /// The sheet's title: the hub card's name.
  static String titleOf(GameGroup group) =>
      PlayHubChoice.values.firstWhere((choice) => choice.group == group).label;

  static Key rowKey(GameMode mode) => ValueKey('game-group-sheet-${mode.name}');

  /// Debug builds only: the Summit Climb (D-49), not a game yet, listed
  /// with the friends' games so its animation preview can be tried.
  static const summitClimbKey = ValueKey('game-group-sheet-summit-climb');
  static const summitClimbTitle = 'Summit Climb';
  static const summitClimbCaption =
      'Climb a mountain as a rope team. Animation preview';
  static const summitClimbBadge = 'Preview';

  @override
  Widget build(BuildContext context) {
    return _ChoiceSheet(
      title: titleOf(group),
      rows: [
        for (final mode in group.modes)
          AppListRow(
            key: rowKey(mode),
            title: mode.label,
            subtitle: mode.longCaption,
            leadingIcon: gameModeIcon(mode),
            leadingTint: AppColors.sage50,
            showChevron: true,
            onTap: () => Navigator.pop(context, mode),
          ),
        if (kDebugMode && group == GameGroup.friends)
          AppListRow(
            key: summitClimbKey,
            title: summitClimbTitle,
            subtitle: summitClimbCaption,
            leadingIcon: AppIcons.mountainSnow,
            leadingTint: AppColors.sage50,
            trailingText: summitClimbBadge,
            showChevron: true,
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.pop(context);
              router?.push(Routes.summitClimbPreview);
            },
          ),
      ],
    );
  }
}

/// An [AppSheet] with a close button and [rows], 8 apart.
class _ChoiceSheet extends StatelessWidget {
  const _ChoiceSheet({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: title,
      onClose: () => Navigator.pop(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final row in rows) ...[
            if (row != rows.first) const SizedBox(height: AppSpacing.xs),
            row,
          ],
        ],
      ),
    );
  }
}
