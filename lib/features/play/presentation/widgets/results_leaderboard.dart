import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/leaderboard.dart';
import '../../application/results_controller.dart';
import 'results_leaderboard_row.dart';

/// The class leaderboard at the foot of the results (frame 132, "Frame 1329"):
/// the heading "Class leaderboard" with "View all", the three chips (Friend,
/// Class, Link), the ranked rows and "First attempt counts for ranking".
///
/// The chips share the width, 16 apart, 36 high; the chosen one is filled
/// Sage-500 and the others have a Sage-500 outline (the design's tabs). The
/// rows are what [status] says: a loader while they load, an [ErrorState]
/// whose "Try again" is [onRetry] when they failed, an [EmptyState] when
/// nobody is ranked, else the rows with the footnote under them. The chips
/// stay in each case, so another scope can be chosen. The loader, error and
/// empty copy is provisional (GAP-21).
///
/// The heading stays "Class leaderboard" whichever chip is chosen, as the
/// design draws it with Friend chosen (INC-35). The current user's row, when
/// the rows have one and [onYouTap] is set, is a button.
class ResultsLeaderboard extends StatelessWidget {
  const ResultsLeaderboard({
    super.key,
    required this.scope,
    required this.status,
    required this.entries,
    required this.onScopeSelected,
    required this.onRetry,
    required this.onViewAll,
    this.onYouTap,
    this.showHeader = true,
  });

  /// The chosen chip.
  final LeaderboardScope scope;
  final ResultsLeaderboardStatus status;
  final List<LeaderboardEntry> entries;

  /// Called with the scope of the chip tapped.
  final ValueChanged<LeaderboardScope> onScopeSelected;
  final VoidCallback onRetry;

  /// "View all": the full leaderboard.
  final VoidCallback onViewAll;

  /// The current user's row was tapped, with that row.
  final ValueChanged<LeaderboardEntry>? onYouTap;

  /// The heading and "View all"; the full leaderboard has its own title.
  final bool showHeader;

  static const title = 'Class leaderboard';
  static const viewAllLabel = 'View all';
  static const footnote = 'First attempt counts for ranking';

  /// What a screen reader says the user's row does when tapped (GAP-37: the
  /// design draws nothing that says so).
  static const youHint = 'Choose how you appear in rankings';

  /// Provisional copy of the states of the rows (GAP-21).
  static const emptyTitle = 'No rankings yet';
  static const emptyMessage = 'Scores for this quiz will show up here.';

  /// Space between the heading, the chips and the rows (spec "Frame 1329":
  /// 8).
  static const gap = AppSpacing.xs;

  /// Space above and below the heading line (spec "Frame 26": 12), which
  /// makes it 48 tall.
  static const headerInset = AppSpacing.sm;

  /// Height of the heading line (spec "Frame 26": 48), and of the tap target
  /// of "View all".
  static const headerHeight = 48.0;

  /// Space between the heading and "View all" (spec "Frame 26": gap 10).
  static const headerGap = 10.0;

  /// Space between two chips (spec "Frame 22": gap 16).
  static const chipGap = AppSpacing.md;

  /// Space around the rows and between them and the footnote (spec "Frame
  /// 1264": padding 8, gap 8).
  static const rowsInset = AppSpacing.xs;

  /// Space above and below the loader.
  static const loaderInset = AppSpacing.xl;

  /// The key of the chip of [scope].
  static Key scopeKey(LeaderboardScope scope) =>
      ValueKey('results-scope-${scope.name}');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          _Header(onViewAll: onViewAll),
          const SizedBox(height: gap),
        ],
        Row(
          children: [
            for (final value in LeaderboardScope.values) ...[
              if (value != LeaderboardScope.values.first)
                const SizedBox(width: chipGap),
              Expanded(
                child: AppChip.choice(
                  key: scopeKey(value),
                  label: value.label,
                  selected: value == scope,
                  onSelected: (_) => onScopeSelected(value),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: gap),
        _body(context),
      ],
    );
  }

  Widget _body(BuildContext context) {
    switch (status) {
      case ResultsLeaderboardStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: loaderInset),
          child: Center(child: AppLoader()),
        );
      case ResultsLeaderboardStatus.failed:
        return ErrorState(onRetry: onRetry);
      case ResultsLeaderboardStatus.ready when entries.isEmpty:
        return const EmptyState(title: emptyTitle, message: emptyMessage);
      case ResultsLeaderboardStatus.ready:
        return Padding(
          padding: const EdgeInsets.all(rowsInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries) ...[
                ResultsLeaderboardRow(
                  key: ValueKey('results-row-${entry.rank}'),
                  entry: entry,
                  onTap: entry.isYou && onYouTap != null
                      ? () => onYouTap!(entry)
                      : null,
                  tapHint: youHint,
                ),
                const SizedBox(height: rowsInset),
              ],
              Text(
                footnote,
                textAlign: TextAlign.center,
                style: AppTypography.c3.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// "Class leaderboard" and the "View all" link (spec 132, "Frame 26"): B2 in
/// the primary colour, B3 in Grey-500 at the end, on a 48 tall line.
class _Header extends StatelessWidget {
  const _Header({required this.onViewAll});

  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: ResultsLeaderboard.headerInset,
            ),
            child: Semantics(
              header: true,
              child: Text(
                ResultsLeaderboard.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.b2.copyWith(color: colors.textPrimary),
              ),
            ),
          ),
        ),
        const SizedBox(width: ResultsLeaderboard.headerGap),
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onViewAll,
            // The whole height of the line is the link's tap target.
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ResultsLeaderboard.headerHeight,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  ResultsLeaderboard.viewAllLabel,
                  maxLines: 1,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
