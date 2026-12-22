import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/leaderboard.dart';
import '../../application/play_providers.dart';
import '../../application/results_controller.dart';
import '../widgets/ranking_privacy_sheet.dart';
import '../widgets/results_leaderboard.dart';

/// The full leaderboard of a quiz (GAP-19, `/play/leaderboard/:quizId`, no
/// frame), behind "View all" on the results (132).
///
/// The back bar says "Class leaderboard" over the quiz's title; under it the
/// results' own section without its heading: the Friend / Class / Link
/// chips, opening on the one the results had chosen, and every ranked row
/// (the results show the top three and the student). The student's row
/// opens the ranking-privacy sheet (133), and the rows load again after it
/// closes. Back pops, or goes to Play on a deep link.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({
    super.key,
    required this.quizId,
    this.scope = ResultsLeaderboardController.initialScope,
  });

  final String quizId;
  final LeaderboardScope scope;

  static const title = ResultsLeaderboard.title;

  /// The scope named in the route's query, or the results' first chip.
  static LeaderboardScope scopeOf(String? name) =>
      LeaderboardScope.values.asNameMap()[name] ??
      ResultsLeaderboardController.initialScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (quizId: quizId, scope: scope);
    final state = ref.watch(fullLeaderboardProvider(args));
    final controller = ref.read(fullLeaderboardProvider(args).notifier);
    final quizTitle = ref.watch(quizProvider(quizId)).value?.title;
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(
              title: title,
              subtitle: quizTitle,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(Routes.play);
                }
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: ResultsLeaderboard(
                  showHeader: false,
                  scope: state.scope,
                  status: state.status,
                  entries: state.entries,
                  onScopeSelected: controller.selectScope,
                  onRetry: controller.retry,
                  onViewAll: () {},
                  onYouTap: (entry) async {
                    await showRankingPrivacySheet(
                      context,
                      quizId: quizId,
                      entry: entry,
                    );
                    if (context.mounted) unawaited(controller.refresh());
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
