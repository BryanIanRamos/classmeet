import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/attempt.dart';
import '../../application/play_providers.dart';
import '../../application/results_controller.dart';
import '../widgets/assigned_results.dart';
import '../widgets/generated_results.dart';
import '../widgets/practice_results.dart';
import '../widgets/ranking_privacy_sheet.dart';
import '../widgets/results_actions.dart';
import '../widgets/results_comparison_card.dart';
import '../widgets/results_headline.dart';
import '../widgets/results_hero.dart';
import '../widgets/results_leaderboard.dart';

/// The results of a finished run (frame 132, `/play/results/:attemptId`),
/// reached from the last question, which it replaces: the celebration art,
/// "Nice work!" with the points and XP earned, this attempt against the one
/// before it, the class leaderboard, and "Review missed" and "Done" pinned
/// under them.
///
/// The page waits for the attempt (a loader under a back bar) and shows an
/// [ErrorState] with a retry if it, the previous attempt, the quiz or its
/// questions fail to load. The leaderboard loads on its own
/// ([ResultsLeaderboardController]), so it never holds the scores back: while
/// it loads, fails or is empty, its section says so and the rest stays. With
/// no previous attempt the card shows this attempt alone. The one message
/// under the art is the design's whatever the score (GAP-38).
///
/// Navigation: "Review missed" → the Mistake Bank (127); "View all" → the full
/// leaderboard (coming soon, GAP-19); "Done" → the Play tab, which reloads
/// itself on being shown (the points and best score moved). The current
/// user's row opens the ranking privacy sheet (133); the design does not say
/// what opens it, so the row is the button (GAP-37). While a page or the sheet
/// opened from here is up, further taps are ignored, so a double tap opens one.
///
/// Practice runs end on score-free pages instead, with the same Back: a
/// generated quiz on [GeneratedResults] (GQ28: the questions reviewed, "What
/// next?" and "Open Mistake Bank"), mistake practice on [PracticeResults]
/// (CP12: the questions reviewed, the mastery rule and "Back to Mistake
/// Bank", which returns to the bank the run was started from, reloaded, or
/// opens it after a deep link). A reader quiz has no results page of its own
/// (it ends in the reader): a link to its results shows [GeneratedResults].
/// An assigned quiz ends on [AssignedResults] (AQ4, "Submission": no grade,
/// no answers; "Back to Class Quizzes" goes back until CF4 is built).
class QuizResultsScreen extends ConsumerStatefulWidget {
  const QuizResultsScreen({super.key, required this.attemptId});

  final String attemptId;

  /// Space around the page's content and between its blocks (spec 132,
  /// "Frame 1149": padding 16, gap 12).
  static const pagePadding = AppSpacing.md;
  static const gap = AppSpacing.sm;

  /// Padding of the buttons' frame (spec "Frame 17": 12).
  static const actionsInset = AppSpacing.sm;

  @override
  ConsumerState<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends ConsumerState<QuizResultsScreen> {
  /// True while a page or the sheet opened from here is up (see the class
  /// comment).
  bool _opening = false;

  Future<void> _open(Future<Object?> Function() open) async {
    if (_opening) return;
    _opening = true;
    try {
      await open();
    } finally {
      _opening = false;
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(attemptReportProvider(widget.attemptId));
    if (report.value case final value?) return _page(context, value);

    final Widget body;
    if (report.hasError && !report.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(QuizResultsScreen.pagePadding),
          child: ErrorState(
            onRetry: () =>
                ref.invalidate(attemptReportProvider(widget.attemptId)),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppNavbarTop(onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  /// "Back to Mistake Bank": pops to the bank the run was started from, so it
  /// keeps its place and chip, or opens it when it is not under the page (a
  /// deep link).
  void _backToMistakeBank() {
    final router = GoRouter.of(context);
    if (pageUnderIs(router, Routes.mistakeBank)) {
      router.pop();
    } else {
      router.go(Routes.mistakeBank);
    }
  }

  Widget _page(BuildContext context, AttemptReport report) {
    switch (report.attempt.kind) {
      // A reader quiz ends back in the reader; its results only open from a
      // link, as a generated quiz's.
      case AttemptKind.generated || AttemptKind.readerQuiz:
        return GeneratedResults(
          quizTitle: report.quiz.title,
          classCode: report.quiz.classCode,
          questionCount: report.attempt.total,
          source: report.source,
          onBack: _back,
          onOpenMistakeBank: () =>
              _open(() => context.push<Object?>(Routes.mistakeBank)),
        );
      case AttemptKind.mistakePractice:
        final answered = {for (final a in report.attempt.answers) a.questionId};
        return PracticeResults(
          questions: [
            for (final q in report.questions)
              if (answered.contains(q.id)) q,
          ],
          onBack: _back,
          onBackToMistakeBank: _backToMistakeBank,
        );
      case AttemptKind.assigned:
        return AssignedResults(
          quizTitle: report.quiz.title,
          answerCount: report.attempt.answers.length,
          onBack: _back,
          onBackToClassQuizzes: _back,
        );
      case AttemptKind.game:
        break;
    }
    const pagePadding = QuizResultsScreen.pagePadding;
    const gap = QuizResultsScreen.gap;
    const inset = QuizResultsScreen.actionsInset;
    final insets = MediaQuery.paddingOf(context);
    final quizId = report.quiz.id;
    final provider = resultsLeaderboardProvider(quizId);
    final leaderboard = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    return Scaffold(
      backgroundColor: AppColors.sprout50,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The art is white up to the top of the screen.
                  ColoredBox(
                    color: context.colors.surfaceWhite,
                    child: SizedBox(height: insets.top),
                  ),
                  const ResultsHero(),
                  Padding(
                    padding: const EdgeInsets.all(pagePadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ResultsHeadline(
                          studyPoints: report.attempt.studyPointsEarned,
                          xp: report.attempt.xpEarned,
                        ),
                        const SizedBox(height: gap),
                        ResultsComparisonCard(
                          attempt: report.attempt,
                          previous: report.previous,
                        ),
                        const SizedBox(height: gap),
                        ResultsLeaderboard(
                          scope: leaderboard.scope,
                          status: leaderboard.status,
                          entries: leaderboard.entries,
                          onScopeSelected: controller.selectScope,
                          onRetry: controller.retry,
                          onViewAll: () => _open(
                            () => context.push<Object?>(
                              Routes.leaderboard(
                                quizId,
                                scope: leaderboard.scope.name,
                              ),
                            ),
                          ),
                          onYouTap: (entry) => _open(
                            () => showRankingPrivacySheet(
                              context,
                              quizId: quizId,
                              entry: entry,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Pinned under the scrolling page, clear of the system navigation
          // bar.
          Padding(
            padding: EdgeInsets.fromLTRB(
              pagePadding + inset,
              inset,
              pagePadding + inset,
              inset + pagePadding + insets.bottom,
            ),
            child: ResultsActions(
              onReviewMissed: () =>
                  _open(() => context.push<Object?>(Routes.mistakeBank)),
              onDone: () => context.go(Routes.play),
            ),
          ),
        ],
      ),
    );
  }
}
