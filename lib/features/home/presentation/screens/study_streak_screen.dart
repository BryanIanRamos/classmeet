import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../application/home_providers.dart';
import '../../application/streak_widget_sync.dart';
import '../widgets/streak_freeze_card.dart';
import '../widgets/streak_hero_card.dart';
import '../widgets/streak_week_card.dart';

/// Study Streak (v2 SS1, `/home/streak`, replaces GAP-08): from "View
/// streak" on Home (8).
///
/// The Ember hero ("CURRENT STREAK", "6 days", the flame), the week ("This
/// week", "6 of 7 days studied", a circle per day from Monday, the legend)
/// and the streak freezes ("1 streak freeze left"), 20 apart, over
/// "Continue studying" (→ the Study tab, 92). The days come from the streak
/// ([streakProvider]) and today from [clockProvider].
///
/// The streak loads under a loader; a failed load shows an [ErrorState] with
/// a retry. Back returns to Home.
class StudyStreakScreen extends ConsumerWidget {
  const StudyStreakScreen({super.key});

  static const title = 'Study Streak';
  static const continueLabel = 'Continue studying';

  /// Space between the cards (spec "Streak details": 20).
  static const cardGap = AppSpacing.lg;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final today = ref.watch(clockProvider)();
    // The home-screen widget opens this page; keep it in step (13.7).
    ref.watch(streakWidgetSyncProvider);

    final Widget card;
    final List<Widget> children;
    if (streak.value case final value?) {
      card = StreakHeroCard(days: value.days);
      children = [
        // 20 under the hero (the page's own), and 20 here: the page's 10
        // between children is less than the design's.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StreakWeekCard(streak: value, today: today),
            const SizedBox(height: cardGap),
            StreakFreezeCard(freezesLeft: value.freezesLeft),
          ],
        ),
      ];
    } else if (streak.hasError && !streak.isLoading) {
      card = ErrorState(onRetry: () => ref.invalidate(streakProvider));
      children = const [];
    } else {
      card = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
      children = const [];
    }

    return StatusScaffold(
      title: title,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.home),
      card: card,
      primaryLabel: continueLabel,
      onPrimary: () => context.go(Routes.study),
      children: children,
    );
  }
}
