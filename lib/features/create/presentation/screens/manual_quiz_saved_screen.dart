import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/quiz.dart';
import '../../application/quiz_generation_controller.dart';

/// "Quiz saved" (v2 CP3, `/create/manual/saved/:quizId`): where a manual quiz
/// lands once saved, from "Save quiz" (CP2) and "Save draft" (CP1).
///
/// A status page: a Sprout card ("MY MATERIALS", "Quiz saved", "Computer
/// Basics Practice is saved to your materials.", the check), the quiz's row
/// ("Manual quiz · 1 question") and "Open quizzes" (→ "Your quizzes", CS5).
/// Back, the system's too, also goes to CS5, as the prototype does: the
/// editor is done.
///
/// The quiz loads under a loader; a failed load shows an [ErrorState] with a
/// retry.
class ManualQuizSavedScreen extends ConsumerWidget {
  const ManualQuizSavedScreen({super.key, required this.quizId});

  final String quizId;

  static const title = 'Manual quiz saved';
  static const eyebrow = 'MY MATERIALS';
  static const heading = 'Quiz saved';
  static const openLabel = 'Open quizzes';

  /// "Computer Basics Practice is saved to your materials."
  static String bodyOf(Quiz quiz) =>
      '${quiz.title} is saved to your materials.';

  /// "Manual quiz · 1 question".
  static String captionOf(Quiz quiz) =>
      'Manual quiz · ${countNoun(quiz.questionCount, 'question')}';

  void _openQuizzes(BuildContext context) => context.go(Routes.studyQuizzes);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(createdQuizProvider(quizId));
    final Widget card;
    final List<Widget> children;
    if (quiz.value case final value?) {
      card = AppStatusCard(
        eyebrow: eyebrow,
        title: heading,
        body: bodyOf(value),
        icon: AppIcons.circleCheck,
        tone: AppStatusTone.sprout,
      );
      children = [AppInfoRow(title: value.title, caption: captionOf(value))];
    } else if (quiz.hasError && !quiz.isLoading) {
      card = ErrorState(
        onRetry: () => ref.invalidate(createdQuizProvider(quizId)),
      );
      children = const [];
    } else {
      card = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
      children = const [];
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openQuizzes(context);
      },
      child: StatusScaffold(
        title: title,
        onBack: () => _openQuizzes(context),
        card: card,
        primaryLabel: openLabel,
        onPrimary: () => _openQuizzes(context),
        children: children,
      ),
    );
  }
}
