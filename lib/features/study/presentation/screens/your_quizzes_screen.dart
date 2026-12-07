import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/models/quiz.dart';
import '../../../play/application/generated_quiz_starter.dart';
import '../../../play/application/play_providers.dart';

/// "Your quizzes" (v2 CS5, `/study/tool/quiz`): the status page that lists
/// the user's quizzes, from the Study tool tile "Quizzes" and where a
/// generated quiz exits to ("Exit quiz" on QS1 and GQ28).
///
/// A Sage card ("MY MATERIALS", "Your quizzes", the open-book glyph), one row
/// per quiz ("Intro to Computing Quiz  ›" over "ITE13 · 20 questions"; an AI
/// quiz says "AI-generated" in its caption), and "Create a quiz" pinned at
/// the bottom (→ the quiz wizard, 114).
///
/// A row opens the quiz the way the design plays it: a quiz the AI made
/// starts a generated run at once (QS1, pushed over this page so "Exit quiz"
/// returns here); any other opens its game setup (123). While a run starts
/// the rows wait; a failed start shows a notice over the rows, and the row
/// tries again.
///
/// The list loads under a loader; a failed load shows an [ErrorState] with a
/// retry, and no quizzes an [EmptyState] (provisional copy: the design has
/// none) over the same "Create a quiz".
class YourQuizzesScreen extends ConsumerWidget {
  const YourQuizzesScreen({super.key});

  static const title = 'Quizzes';
  static const eyebrow = 'MY MATERIALS';
  static const heading = 'Your quizzes';
  static const body = 'Choose a quiz that’s ready to play.';
  static const createLabel = 'Create a quiz';

  /// Copy of the empty list. Provisional.
  static const emptyTitle = 'No quizzes yet';
  static const emptyMessage = 'Quizzes you make or save show up here.';

  /// "ITE13 · 20 questions", "ITE13 · AI-generated · 10 questions", or for
  /// a quiz written by hand (no class) "Manual quiz · 1 question", as CP3.
  static String captionOf(Quiz quiz) => [
    if (quiz.classCode.isNotEmpty) quiz.classCode,
    if (quiz.isAiGenerated) 'AI-generated',
    if (quiz.isManual) 'Manual quiz',
    countNoun(quiz.questionCount, 'question'),
  ].join(' · ');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.study);
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Quiz quiz) async {
    if (!quiz.isAiGenerated) {
      unawaited(context.push<void>(Routes.quizSetup(quiz.id)));
      return;
    }
    final attemptId = await ref
        .read(generatedQuizStarterProvider.notifier)
        .start(quiz.id);
    if (attemptId == null || !context.mounted) return;
    unawaited(context.push<void>(Routes.question(attemptId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzes = ref.watch(myQuizzesProvider);
    final start = ref.watch(generatedQuizStarterProvider);
    const card = AppStatusCard(
      eyebrow: eyebrow,
      title: heading,
      body: body,
      icon: AppIcons.bookOpen,
    );
    final List<Widget> children;
    if (quizzes.value case final list?) {
      children = list.isEmpty
          ? const [EmptyState(title: emptyTitle, message: emptyMessage)]
          : [
              if (start.failed)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.xs),
                  child: AppAlert(
                    tone: AppAlertTone.error,
                    title: GeneratedQuizStarter.failureTitle,
                    message: GeneratedQuizStarter.failureMessage,
                  ),
                ),
              for (final quiz in list)
                AppInfoRow(
                  title: quiz.title,
                  caption: captionOf(quiz),
                  onTap: start.starting
                      ? null
                      : () => _open(context, ref, quiz),
                ),
            ];
    } else if (quizzes.hasError && !quizzes.isLoading) {
      children = [ErrorState(onRetry: () => ref.invalidate(myQuizzesProvider))];
    } else {
      children = const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }
    return StatusScaffold(
      title: title,
      onBack: () => _back(context),
      card: card,
      primaryLabel: createLabel,
      onPrimary: () => context.push<void>(Routes.quizSource),
      children: children,
    );
  }
}
