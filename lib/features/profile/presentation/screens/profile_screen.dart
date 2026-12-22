import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_item.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/profile.dart';
import '../../../friends/application/people_providers.dart';
import '../../../friends/presentation/widgets/follow_counts_line.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/mascot_providers.dart';
import '../../application/profile_providers.dart';
import '../widgets/mascot_card.dart';

/// Profile (v2 PP1, `/profile`), from the avatar on the tab roots.
///
/// The picture, the username (D-19) over "@bryan · BSIT 2A · CSU" and
/// "5 followers · 3 following" (D-35: each opens the student's list; left
/// out until the counts load), tiles for friends, reviewers and the best
/// streak, the owl mascot's card (D-44: "Customize" opens My owl),
/// "Edit profile" (a placeholder,
/// GAP-72) and "Share profile" (copies "Add me on ClassMeet: @bryan"), the
/// card on who the student's reviewers helped, the badges with "View all"
/// (GAP-73), then rows to the student's public profile (D-43), their quizzes
/// and the wallet. The gear
/// in the top bar opens Settings (PP4).
///
/// Badges reward growth and helping: an unearned one is drawn grey. Loading
/// shows an [AppLoader]; a failed load shows an [ErrorState] whose retry
/// loads again. Back pops, or goes to Home on a deep link.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  static const title = 'Profile';
  static const settingsLabel = 'Settings';
  static const editLabel = 'Edit profile';
  static const shareLabel = 'Share profile';
  static const sharedNote = 'Profile copied. Paste it in any chat.';
  static const friendsLabel = 'Friends';
  static const reviewersLabel = 'Reviewers';
  static const streakLabel = 'Best streak';
  static const badgesTitle = 'Badges';
  static const viewAllLabel = 'View all';
  static const badgesNote =
      'Badges reward growth and helping, not just time spent.';
  static const noBadges =
      'No badges yet. Improve on a retake or help a classmate to earn one.';
  static const noHelpTitle = 'Share a reviewer to help your classmates';
  static const noHelpLine =
      'Reviewers you share show here with how many students used them.';
  static const reviewersRowTitle = 'My reviewers and quizzes';
  static const walletRowTitle = 'Wallet and credits';

  /// The owl mascot's card (D-44).
  static const owlTitle = 'Your owl';

  /// The row to the student's profile as others see it (D-43).
  static const publicRowTitle = 'See your public profile';
  static const publicRowLine = 'What classmates see, with likes and comments';

  /// The picture's diameter (PP1: 84).
  static const avatarSize = 84.0;

  /// The glyph shown when the student has no picture.
  static const avatarIconSize = 32.0;

  /// A badge's circle and glyph.
  static const badgeSize = 48.0;
  static const badgeIconSize = 24.0;

  /// Space between the page's parts (PP1: 14).
  static const gap = AppSpacing.md;

  /// "@bryan · BSIT 2A · CSU", with empty parts skipped.
  static String detailLineOf(String handle, UserProfile user) => [
    handle,
    user.programLabel,
    user.schoolShort,
  ].where((part) => part.isNotEmpty).join(' · ');

  /// What "Share profile" copies.
  static String shareTextOf(String handle) => 'Add me on ClassMeet: $handle';

  /// "21 days".
  static String streakOf(int days) => countNoun(days, 'day');

  /// "Your reviewers helped 86 classmates".
  static String helpedOf(int count) =>
      'Your reviewers helped ${countNoun(count, 'classmate')}';

  /// "Number Systems Reviewer · 41 students · 12 said it helped".
  static String topReviewerOf(ProfileSummary s) =>
      '${s.topReviewer} · ${countNoun(s.topReviewerStudents, 'student')}'
      ' · ${s.topReviewerHelped} said it helped';

  /// "Your comments were marked helpful 58 times".
  static String helpfulOf(int count) =>
      'Your comments were marked helpful ${countNoun(count, 'time')}';

  /// "14 shared · 3 private".
  static String reviewersLineOf(ProfileSummary s) =>
      '${s.reviewersShared} shared · ${s.reviewersPrivate} private';

  /// "300 points · 24 Talons" (the design's "AI credits" are Talons, D-27).
  static String walletLineOf(int points, int talons) =>
      '${countNoun(points, 'point')} · ${countNoun(talons, 'Talon')}';

  /// The glyph of a badge.
  static IconData iconOf(BadgeKind kind) => switch (kind) {
    BadgeKind.comeback => AppIcons.trophy,
    BadgeKind.helper => AppIcons.heart,
    BadgeKind.examReady => AppIcons.graduationCap,
    BadgeKind.mistakeFixer => AppIcons.circleCheck,
  };

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  var _shared = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _share(String handle) async {
    await Clipboard.setData(
      ClipboardData(text: ProfileScreen.shareTextOf(handle)),
    );
    if (mounted) setState(() => _shared = true);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(profilePageProvider);
    final page = view.value;

    final Widget body;
    if (page != null) {
      body = _content(context, page);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(profilePageProvider)),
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
            AppNavbarTop(
              title: ProfileScreen.title,
              onBack: _back,
              trailing: [
                AppNavbarItem.icon(
                  icon: AppIcons.settings,
                  semanticLabel: ProfileScreen.settingsLabel,
                  onTap: () => context.push(Routes.settings),
                ),
              ],
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ProfilePage page) {
    final colors = context.colors;
    final summary = page.summary;
    final user = page.user;
    final blocks = <Widget>[
      Column(
        children: [
          _Avatar(asset: user.avatarAsset),
          const SizedBox(height: AppSpacing.xxs),
          Semantics(
            header: true,
            child: Text(
              user.username,
              textAlign: TextAlign.center,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
          ),
          Text(
            ProfileScreen.detailLineOf(page.handle, user),
            textAlign: TextAlign.center,
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          if (ref.watch(personProvider(user.id)).value case final me?) ...[
            const SizedBox(height: AppSpacing.xxs),
            FollowCountsLine(
              followers: me.followers,
              following: me.following,
              onFollowers: () => context.push(Routes.personFollowers(user.id)),
              onFollowing: () => context.push(Routes.personFollowing(user.id)),
            ),
          ],
        ],
      ),
      if (ref.watch(myMascotProvider).value case final mascot?)
        MascotCard(
          mascot: mascot,
          title: ProfileScreen.owlTitle,
          onCustomize: () => context.push(Routes.mascot),
        ),
      Row(
        children: [
          Expanded(
            child: _Tile(
              value: '${page.friends}',
              label: ProfileScreen.friendsLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Tile(
              value: '${summary.reviewersShared}',
              label: ProfileScreen.reviewersLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Tile(
              value: ProfileScreen.streakOf(summary.bestStreakDays),
              label: ProfileScreen.streakLabel,
            ),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: ProfileScreen.editLabel,
                  style: AppButtonStyle.outline,
                  expand: true,
                  onPressed: () => context.push(Routes.editProfile),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: ProfileScreen.shareLabel,
                  style: AppButtonStyle.outline,
                  expand: true,
                  onPressed: () => _share(page.handle),
                ),
              ),
            ],
          ),
          if (_shared) ...[
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              liveRegion: true,
              child: Text(
                ProfileScreen.sharedNote,
                textAlign: TextAlign.center,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ],
      ),
      _HelpedCard(summary: summary),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: ProfileScreen.badgesTitle,
            actionLabel: summary.badges.isEmpty
                ? null
                : ProfileScreen.viewAllLabel,
            onActionTap: summary.badges.isEmpty
                ? null
                : () => context.push(Routes.badges),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (summary.badges.isEmpty)
            Text(
              ProfileScreen.noBadges,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, badge) in summary.badges.take(4).indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(child: _Badge(badge: badge)),
                ],
                // Keeps four columns when fewer badges are shown.
                for (var i = summary.badges.length; i < 4; i++) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              ProfileScreen.badgesNote,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
      Column(
        children: [
          PlanRow(
            icon: AppIcons.eye,
            title: ProfileScreen.publicRowTitle,
            subtitle: ProfileScreen.publicRowLine,
            onTap: () => context.push(Routes.person(user.id)),
          ),
          PlanRow(
            icon: AppIcons.bookOpen,
            title: ProfileScreen.reviewersRowTitle,
            subtitle: ProfileScreen.reviewersLineOf(summary),
            onTap: () => context.push(Routes.studyQuizzes),
          ),
          PlanRow(
            icon: AppIcons.coins,
            title: ProfileScreen.walletRowTitle,
            subtitle: ProfileScreen.walletLineOf(
              page.wallet.studyPoints,
              page.wallet.talons,
            ),
            onTap: () => context.push(Routes.wallet),
          ),
        ],
      ),
    ];
    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      itemCount: blocks.length,
      separatorBuilder: (_, _) => const SizedBox(height: ProfileScreen.gap),
      itemBuilder: (_, i) => blocks[i],
    );
  }
}

/// The 84 Grey-50 circle with the student's picture, or a person glyph.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.asset});

  final String? asset;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: Container(
        width: ProfileScreen.avatarSize,
        height: ProfileScreen.avatarSize,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: AppColors.grey50,
          shape: BoxShape.circle,
        ),
        child: asset == null
            ? const Icon(
                AppIcons.user,
                size: ProfileScreen.avatarIconSize,
                color: AppColors.sage500,
              )
            : Image.asset(
                asset!,
                width: ProfileScreen.avatarSize,
                height: ProfileScreen.avatarSize,
                fit: BoxFit.cover,
                cacheWidth: (ProfileScreen.avatarSize * dpr).round(),
              ),
      ),
    );
  }
}

/// A number over its label on Grey-50 (PP1 "Friends", "Reviewers", "Best
/// streak").
class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xxs / 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Your reviewers helped 86 classmates", the most used reviewer and the
/// helpful marks; an invitation to share before anything was shared.
class _HelpedCard extends StatelessWidget {
  const _HelpedCard({required this.summary});

  final ProfileSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final helped = summary.helpedClassmates > 0;
    final line = AppTypography.c1.copyWith(color: colors.textSecondary);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            helped
                ? ProfileScreen.helpedOf(summary.helpedClassmates)
                : ProfileScreen.noHelpTitle,
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (!helped)
            Text(ProfileScreen.noHelpLine, style: line)
          else if (summary.topReviewer != null)
            Text(ProfileScreen.topReviewerOf(summary), style: line),
          if (summary.helpfulMarks > 0) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(ProfileScreen.helpfulOf(summary.helpfulMarks), style: line),
          ],
        ],
      ),
    );
  }
}

/// A badge: its circle and glyph over the title and caption, grey until it
/// is earned.
class _Badge extends StatelessWidget {
  const _Badge({required this.badge});

  final ProfileBadge badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final earned = badge.earned;
    return Semantics(
      label:
          '${badge.title}, ${badge.caption}'
          '${earned ? '' : ', not earned yet'}',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: ProfileScreen.badgeSize,
            height: ProfileScreen.badgeSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: earned ? AppColors.talon50 : AppColors.grey50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              ProfileScreen.iconOf(badge.kind),
              size: ProfileScreen.badgeIconSize,
              color: earned ? AppColors.plume500 : AppColors.grey400,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            badge.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.c2.copyWith(
              color: earned ? colors.textPrimary : colors.textSecondary,
            ),
          ),
          Text(
            badge.caption,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.c3.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
