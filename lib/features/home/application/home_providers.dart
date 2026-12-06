import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/material.dart';
import '../../../data/models/quest.dart';
import '../../../data/models/streak.dart';
import '../../../data/models/study_plan.dart';
import '../../../data/models/wallet.dart';
import '../../../data/providers.dart';
import '../../profile/application/profile_providers.dart';

export '../../profile/application/profile_providers.dart' show walletProvider;

/// Progress toward the next talon reward: "+16 talons", 171/300 (14).
final rewardProgressProvider = FutureProvider<RewardProgress>(
  (ref) => ref.watch(walletRepositoryProvider).fetchRewardProgress(),
);

/// The study streak card (8).
final streakProvider = FutureProvider<Streak>(
  (ref) => ref.watch(walletRepositoryProvider).fetchStreak(),
);

/// "3 activities remaining" on the hero card (8).
final dailyProgressProvider = FutureProvider<DailyProgress>(
  (ref) => ref.watch(studyPlanRepositoryProvider).fetchDailyProgress(),
);

/// Started, unfinished materials: "Pick up where you left off" and the
/// hero card's "Continue studying" target (8).
final inProgressMaterialsProvider = FutureProvider<List<StudyMaterial>>(
  (ref) => ref.watch(materialRepositoryProvider).fetchInProgress(),
);

/// "Coming up next" (8): upcoming deadlines, soonest first.
final upcomingGoalsProvider = FutureProvider<List<PlanGoal>>(
  (ref) => ref.watch(studyPlanRepositoryProvider).fetchUpcoming(),
);

/// Talon-earning quests: "Earn more talon credits" (8) and the daily quests
/// of Talon credits (14). Invalidate it after claiming or completing one.
final questsProvider = FutureProvider<List<Quest>>(
  (ref) => ref.watch(questRepositoryProvider).fetchQuests(),
);

/// The talons earned and used, newest first (Talon history, AH4). It is
/// read again each time the page opens.
final talonHistoryProvider = FutureProvider.autoDispose<List<TalonEntry>>(
  (ref) => ref.watch(walletRepositoryProvider).fetchTalonHistory(),
);

/// What the top of Home needs before it can show anything: the hero card
/// and the two stat cards. One failure shows the dashboard's error state.
typedef HomeSummary = ({DailyProgress today, Streak streak, Wallet wallet});

final homeSummaryProvider = FutureProvider<HomeSummary>((ref) async {
  final (today, streak, wallet) = await (
    ref.watch(dailyProgressProvider.future),
    ref.watch(streakProvider.future),
    ref.watch(walletProvider.future),
  ).wait;
  return (today: today, streak: streak, wallet: wallet);
});
