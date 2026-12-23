import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/mascot.dart';
import '../../../../data/models/profile.dart';
import '../../application/profile_providers.dart';
import '../widgets/owl_copy.dart';
import '../widgets/profile_badge_icon.dart';

/// Badges (GAP-73, `/profile/badges`, no frame): PP1's "View all".
///
/// A card with "3 of 4 earned" over a bar and the rule (badges reward
/// growth and helping, not time spent), then "Earned" and "Still to earn":
/// a card per badge with its medal, title, what earned it (or what earns
/// it), how it is earned, and the owl pieces it unlocks (D-44). Loading
/// shows an [AppLoader], a failed load an [ErrorState], no badges an
/// [EmptyState].
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  static const title = 'Badges';
  static const rule = 'Badges reward growth and helping, not time spent.';
  static const earnedTitle = 'Earned';
  static const toEarnTitle = 'Still to earn';
  static const emptyTitle = 'No badges yet';
  static const emptyMessage =
      'Improve on a retake or help a classmate to earn one.';

  /// "3 of 4 earned".
  static String earnedOf(int earned, int total) => '$earned of $total earned';

  /// How a badge of [kind] is earned.
  static String howOf(BadgeKind kind) => switch (kind) {
    BadgeKind.comeback => 'Score 20 points higher on a quiz retake.',
    BadgeKind.helper => 'Help 10 classmates with your reviewers or comments.',
    BadgeKind.examReady => 'Reach 80% readiness before an exam.',
    BadgeKind.mistakeFixer => 'Fix 50 questions from your Mistake Bank.',
  };

  /// The owl pieces the badge [badgeId] unlocks (D-44).
  static List<OwlPiece> piecesOf(String badgeId) => [
    for (final piece in <OwlPiece>[
      ...OwlFeathers.values,
      ...OwlAccent.values,
      ...OwlHat.values,
      ...OwlGlasses.values,
      ...OwlNeckwear.values,
    ])
      if (piece.unlock case OwlBadge(badgeId: final id) when id == badgeId)
        piece,
  ];

  /// "Unlocks Gold feathers for your owl".
  static String unlocksOf(List<OwlPiece> pieces) =>
      'Unlocks ${pieces.map(_pieceName).join(', ')} for your owl';

  static String _pieceName(OwlPiece piece) => switch (piece) {
    OwlFeathers() => '${OwlCopy.pieceOf(piece)} feathers',
    OwlAccent() => '${OwlCopy.pieceOf(piece)} accent',
    _ => OwlCopy.pieceOf(piece),
  };

  /// The key of a badge's card.
  static Key cardKeyOf(String badgeId) => ValueKey('badge-card-$badgeId');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(profileBadgesProvider);
    final badges = view.value;
    final Widget body;
    if (badges != null) {
      body = badges.isEmpty
          ? const Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: EmptyState(title: emptyTitle, message: emptyMessage),
              ),
            )
          : _list(context, badges);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(
            onRetry: () => ref.invalidate(profileBadgesProvider),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(title: title, onBack: () => _back(context)),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<ProfileBadge> badges) {
    final colors = context.colors;
    final earned = [
      for (final b in badges)
        if (b.earned) b,
    ];
    final toEarn = [
      for (final b in badges)
        if (!b.earned) b,
    ];
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      children: [
        AppCard(
          color: AppColors.talon50,
          borderColor: AppColors.talon100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                earnedOf(earned.length, badges.length),
                style: AppTypography.h5.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppProgressBar(
                value: earned.length / badges.length,
                color: AppColors.plume500,
                trackColor: AppColors.white,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                rule,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        for (final (heading, group) in [
          (earnedTitle, earned),
          (toEarnTitle, toEarn),
        ])
          if (group.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            SectionHeader(title: heading),
            for (final badge in group) ...[
              const SizedBox(height: AppSpacing.sm),
              _BadgeCard(badge: badge),
            ],
          ],
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});

  final ProfileBadge badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pieces = BadgesScreen.piecesOf(badge.id);
    final how = BadgesScreen.howOf(badge.kind);
    final unlocks = pieces.isEmpty ? null : BadgesScreen.unlocksOf(pieces);
    return Semantics(
      label: [
        badge.title,
        badge.caption,
        if (!badge.earned) 'not earned yet',
        how,
        ?unlocks,
      ].join('. '),
      excludeSemantics: true,
      child: AppCard(
        key: BadgesScreen.cardKeyOf(badge.id),
        color: AppColors.white,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileBadgeIcon(badge: badge),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge.title,
                    style: AppTypography.s2.copyWith(
                      color: badge.earned
                          ? colors.textPrimary
                          : colors.textSecondary,
                    ),
                  ),
                  Text(
                    badge.caption,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    how,
                    style: AppTypography.b4.copyWith(color: colors.textPrimary),
                  ),
                  if (unlocks != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      unlocks,
                      style: AppTypography.c1.copyWith(
                        color: colors.textAccent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
