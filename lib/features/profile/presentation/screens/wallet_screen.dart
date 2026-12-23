import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/quest.dart';
import '../../../../data/models/wallet_offers.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/profile_providers.dart';

/// The wallet (v2 PP2, `/profile/wallet`), from Profile's "Wallet and
/// credits".
///
/// Study points and Talons side by side, "Earn study points" (the design's
/// "Earn free Talons": Talons are paid only, D-33; one row per
/// quest: the daily quiz, the streak milestone and the weekly survey, each
/// opening its page, then "Invite a classmate" → Add friend), "Buy Talons"
/// (three packs) and "Go Premium" (PP3). The design's "AI credits" are
/// Talons (D-27). Nothing is paid in the app yet: a pack shows a note that
/// buying comes later (GAP-75).
///
/// Loading shows an [AppLoader]; a failed load shows an [ErrorState] whose
/// retry loads again. Back pops, or goes to Profile on a deep link.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  static const title = 'Wallet';
  static const pointsLabel = 'Study points';
  static const pointsCaption = 'For game items and badges';
  static const talonsLabel = 'Talons';
  static const talonsCaption = 'For AI features';
  static const earnTitle = 'Earn study points';
  static const buyTitle = 'Buy Talons';
  static const payNote = 'Pay with GCash or Maya';
  static const buyLaterNote =
      "Buying Talons isn't available yet. Nothing was charged.";
  static const premiumLabel = 'Go Premium';
  static const inviteTitle = 'Invite a classmate';
  static const noQuests = 'No quests right now. Check back tomorrow.';

  /// The row title of a quest: "Daily GE quiz", "7-day streak", "Answer a
  /// short survey".
  static String questTitleOf(Quest quest) => switch (quest.kind) {
    QuestKind.daily => 'Daily GE quiz',
    QuestKind.milestone => '${quest.total}-day streak',
    QuestKind.survey => 'Answer a short survey',
  };

  /// "+25 points": study points, as the section title says ("Earn study
  /// points"; the full noun cut the daily line at 360). Quests and invites
  /// never give Talons: those are paid only (D-33).
  static String rewardOf(int points) => '+${countNoun(points, 'point')}';

  /// "+25 points · resets at midnight", "+25 points · 4 days to go", "+25
  /// points".
  static String questLineOf(Quest quest) {
    final reward = rewardOf(quest.rewardStudyPoints);
    return switch (quest.kind) {
      QuestKind.daily => '$reward · resets at midnight',
      QuestKind.milestone =>
        quest.remaining == 0
            ? '$reward · reached'
            : '$reward · ${countNoun(quest.remaining, 'day')} to go',
      QuestKind.survey => reward,
    };
  }

  /// "+50 points when they join".
  static String inviteLineOf(int points) =>
      '${rewardOf(points)} when they join';

  /// "20 Talons".
  static String packTalonsOf(TalonPack pack) => countNoun(pack.talons, 'Talon');

  /// "PHP 49".
  static String priceOf(int php) => 'PHP $php';

  /// Where a quest's row leads.
  static String routeOf(Quest quest) => switch (quest.kind) {
    QuestKind.daily => Routes.dailyQuiz,
    QuestKind.milestone => Routes.streak,
    QuestKind.survey => Routes.weeklySurvey,
  };

  static IconData iconOf(Quest quest) => switch (quest.kind) {
    QuestKind.daily => AppIcons.clipboardCheck,
    QuestKind.milestone => AppIcons.flame,
    QuestKind.survey => AppIcons.notebookPen,
  };

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  var _buyTapped = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(walletPageProvider);
    final page = view.value;

    final Widget body;
    if (page != null) {
      body = _content(context, page);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(walletPageProvider)),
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
            AppNavbarTop(title: WalletScreen.title, onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WalletPage page) {
    final colors = context.colors;
    final offers = page.offers;
    final note = AppTypography.c1.copyWith(color: colors.textSecondary);
    final blocks = <Widget>[
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Balance(
                label: WalletScreen.pointsLabel,
                value: page.wallet.studyPoints,
                caption: WalletScreen.pointsCaption,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Balance(
                label: WalletScreen.talonsLabel,
                value: page.wallet.talons,
                caption: WalletScreen.talonsCaption,
              ),
            ),
          ],
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: WalletScreen.earnTitle),
          const SizedBox(height: AppSpacing.xs),
          if (page.quests.isEmpty && offers.inviteStudyPoints == 0)
            Text(WalletScreen.noQuests, style: note),
          for (final quest in page.quests)
            PlanRow(
              icon: WalletScreen.iconOf(quest),
              title: WalletScreen.questTitleOf(quest),
              subtitle: WalletScreen.questLineOf(quest),
              onTap: () => context.push(WalletScreen.routeOf(quest)),
            ),
          if (offers.inviteStudyPoints > 0)
            PlanRow(
              icon: AppIcons.userPlus,
              title: WalletScreen.inviteTitle,
              subtitle: WalletScreen.inviteLineOf(offers.inviteStudyPoints),
              onTap: () => context.push(Routes.addFriend),
            ),
        ],
      ),
      if (offers.packs.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: WalletScreen.buyTitle),
            const SizedBox(height: AppSpacing.sm),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, pack) in offers.packs.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _Pack(
                        pack: pack,
                        onTap: () => setState(() => _buyTapped = true),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_buyTapped)
              const AppAlert(
                title: WalletScreen.buyLaterNote,
                tone: AppAlertTone.info,
              )
            else
              Text(
                WalletScreen.payNote,
                textAlign: TextAlign.center,
                style: note,
              ),
          ],
        ),
      if (offers.plans.isNotEmpty)
        AppButton(
          label: WalletScreen.premiumLabel,
          style: AppButtonStyle.outline,
          expand: true,
          onPressed: () => context.push(Routes.premium),
        ),
    ];
    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      itemCount: blocks.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, i) => blocks[i],
    );
  }
}

/// A balance on Talon-50: its name, the amount and what it is for.
class _Balance extends StatelessWidget {
  const _Balance({
    required this.label,
    required this.value,
    required this.caption,
  });

  final String label;
  final int value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$label: $value. $caption',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.talon50,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.grey300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c2.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '$value',
              style: AppTypography.h5.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              caption,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Talon pack: "20 Talons" over "PHP 49" in an outlined box.
class _Pack extends StatelessWidget {
  const _Pack({required this.pack, required this.onTap});

  final TalonPack pack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final talons = WalletScreen.packTalonsOf(pack);
    final price = WalletScreen.priceOf(pack.pricePhp);
    return Semantics(
      button: true,
      label: '$talons, $price',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: AppColors.grey300),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  talons,
                  textAlign: TextAlign.center,
                  style: AppTypography.b4.copyWith(color: colors.textPrimary),
                ),
                Text(
                  price,
                  textAlign: TextAlign.center,
                  style: AppTypography.s2.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
