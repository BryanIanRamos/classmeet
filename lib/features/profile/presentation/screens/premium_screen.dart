import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/wallet_offers.dart';
import '../../application/profile_providers.dart';

/// Premium (v2 PP3, `/profile/premium`), from the wallet's "Go Premium".
///
/// "Study without limits", the Free and Premium plans with what each
/// includes, the ways to pay (Monthly or the exam season pass, which set
/// the Premium price), then "Upgrade to Premium" pinned at the bottom.
/// Nothing is paid in the app yet: Upgrade shows a note that it comes later
/// (GAP-75).
///
/// Loading shows an [AppLoader]; a failed load shows an [ErrorState] whose
/// retry loads again; no plans on sale show an [EmptyState]. Back pops, or
/// goes to the wallet on a deep link.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  static const title = 'Premium';
  static const heading = 'Study without limits';
  static const intro =
      'The core stays free. Premium is for heavy AI use before exams.';
  static const freeName = 'Free';
  static const freePrice = 'PHP 0';
  static const freeFeatures = [
    'Quizzes, flashcards, Streak Run',
    'Basic AI explanations',
    'Buy Talons for AI as needed',
  ];
  static const premiumName = 'Premium';
  static const premiumFeatures = [
    'Unlimited AI generations',
    'Unlimited uploads and offline packs',
    'Full Reviewer Quest and analytics',
  ];
  static const upgradeLabel = 'Upgrade to Premium';
  static const payNote = 'Pay with GCash or Maya · cancel anytime';
  static const laterNote = "Premium isn't available yet. Nothing was charged.";
  static const noPlansTitle = 'Premium is not on sale right now';
  static const noPlansMessage = 'The free plan keeps everything you use.';

  /// The tick box beside a feature (PP3: 16, radius 4).
  static const tickSize = 16.0;
  static const tickIconSize = 12.0;

  /// "PHP 99 / month", "PHP 249 / 3 months".
  static String priceOf(PremiumPlan plan) => plan.months == 1
      ? 'PHP ${plan.pricePhp} / month'
      : 'PHP ${plan.pricePhp} / ${plan.months} months';

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  String? _planId;
  var _upgradeTapped = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.wallet);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(walletOffersProvider);
    final plans = view.value?.plans;

    final Widget body;
    if (plans != null && plans.isEmpty) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: PremiumScreen.noPlansTitle,
            message: PremiumScreen.noPlansMessage,
          ),
        ),
      );
    } else if (plans != null) {
      final plan = plans.firstWhere(
        (p) => p.id == _planId,
        orElse: () => plans.first,
      );
      body = ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        children: [
          Semantics(
            header: true,
            child: Text(
              PremiumScreen.heading,
              style: AppTypography.h5.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            PremiumScreen.intro,
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          const _PlanCard(
            name: PremiumScreen.freeName,
            price: PremiumScreen.freePrice,
            features: PremiumScreen.freeFeatures,
            highlighted: false,
          ),
          const SizedBox(height: AppSpacing.md),
          _PlanCard(
            name: PremiumScreen.premiumName,
            price: PremiumScreen.priceOf(plan),
            features: PremiumScreen.premiumFeatures,
            highlighted: true,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final p in plans)
                AppChip.choice(
                  label: p.label,
                  selected: p.id == plan.id,
                  onSelected: (_) => setState(() => _planId = p.id),
                ),
            ],
          ),
        ],
      );
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(
            onRetry: () => ref.invalidate(walletOffersProvider),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: PremiumScreen.title, onBack: _back),
            Expanded(child: body),
            if (plans != null && plans.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_upgradeTapped) ...[
                      const AppAlert(
                        title: PremiumScreen.laterNote,
                        tone: AppAlertTone.info,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    AppButton(
                      label: PremiumScreen.upgradeLabel,
                      expand: true,
                      onPressed: () => setState(() => _upgradeTapped = true),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      PremiumScreen.payNote,
                      textAlign: TextAlign.center,
                      style: AppTypography.c1.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A plan: its name and price over what it includes, each beside a tick.
/// The Premium card has the darker outline and filled ticks.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.name,
    required this.price,
    required this.features,
    required this.highlighted,
  });

  final String name;
  final String price;
  final List<String> features;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$name, $price. ${features.join(', ')}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(
            color: highlighted ? AppColors.grey500 : AppColors.grey300,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: AppTypography.s1.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  price,
                  style: AppTypography.b4.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            for (final feature in features) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Container(
                    width: PremiumScreen.tickSize,
                    height: PremiumScreen.tickSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: highlighted
                          ? AppColors.sage500
                          : AppColors.sage100,
                      borderRadius: BorderRadius.circular(AppRadii.xs / 2),
                    ),
                    child: Icon(
                      AppIcons.check,
                      size: PremiumScreen.tickIconSize,
                      color: highlighted ? AppColors.onFill : AppColors.sage500,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      feature,
                      style: AppTypography.b3.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
