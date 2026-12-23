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
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/people.dart';
import '../../../../data/models/sharing.dart';
import '../../../../data/models/work_feedback.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../../profile/application/mascot_providers.dart';
import '../../../profile/presentation/widgets/mascot_card.dart';
import '../../application/people_providers.dart';
import '../../application/work_feedback_providers.dart';
import '../widgets/follow_button.dart';
import '../widgets/follow_counts_line.dart';
import '../widgets/follow_failed_alert.dart';

/// Someone's profile as other students see it (D-35, `/friends/person/:id`;
/// no Figma frame, laid out like PP1), from the owner card on a shared
/// link, a follow list or the reader's credit.
///
/// The picture (a person glyph: others' pictures aren't served yet), the
/// name over "@ara.m · BSCS 3A · CSU", a "Follows you" tag when they do,
/// "7 followers · 3 following" (each opens its list), Follow / Following
/// across the page, their owl mascot (D-44: look, motto, vibes, subject,
/// traits), then Reviewers / Quizzes / Best streak tiles and what
/// they shared beyond Private, by kind ("Shared reviewers"), each with its
/// likes and comments (D-43); a row opens its link's page, where the work
/// opens and is liked and commented on. Someone who shared nothing says so.
///
/// The student's own id shows their page as others see it, with a note in
/// place of Follow. Loading shows an [AppLoader]; a failed load an
/// [ErrorState] whose retry loads it again. Back pops, or goes to the
/// Friends tab on a deep link.
class PersonProfileScreen extends ConsumerWidget {
  const PersonProfileScreen({super.key, required this.personId});

  final String personId;

  static const title = 'Profile';
  static const followsYouLabel = 'Follows you';
  static const selfNote = 'This is how other students see your profile.';
  static const reviewersLabel = 'Reviewers';
  static const quizzesLabel = 'Quizzes';
  static const streakLabel = 'Best streak';
  static const myOwlTitle = 'Your owl';

  /// "Ara Dela Cruz's owl".
  static String owlTitleOf(String name) => "$name's owl";

  /// The picture's diameter (as PP1: 84).
  static const avatarSize = 84.0;
  static const _avatarIconSize = 32.0;

  /// Space between the page's parts (as PP1: 16).
  static const gap = AppSpacing.md;

  /// "@ara.m · BSCS 3A · CSU", with empty parts skipped.
  static String detailLineOf(PublicProfile p) => [
    p.person.handle,
    p.programLabel,
    p.schoolShort,
  ].where((part) => part.isNotEmpty).join(' · ');

  /// "Shared reviewers", "Shared quizzes".
  static String sectionTitleOf(SharedKind kind) =>
      'Shared ${kind.plural.toLowerCase()}';

  /// "18 pages · CSC126", with "24 likes · 3 comments" on a line under it
  /// once they load (D-43).
  static String workLineOf(SharedWork work, [WorkReactions? reactions]) => [
    [
      countNoun(work.itemCount, work.kind.unit),
      if (work.classCode.isNotEmpty) work.classCode,
    ].join(' · '),
    if (reactions != null) reactionsLineOf(reactions),
  ].join('\n');

  /// "Ara Matias hasn't shared anything yet."
  static String emptyOf(String name) => "$name hasn't shared anything yet.";

  /// The key of the row for [work].
  static Key workKeyOf(SharedWork work) => ValueKey('person-work-${work.code}');

  /// The glyph of a shared row.
  static IconData iconOf(SharedKind kind) => switch (kind) {
    SharedKind.quiz => AppIcons.notebookPen,
    SharedKind.reviewer => AppIcons.bookOpen,
    SharedKind.flashcards => AppIcons.layers,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(personProvider(personId));
    final Widget body;
    if (view.value case final profile?) {
      body = _content(context, ref, profile);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(
            onRetry: () => ref.invalidate(personProvider(personId)),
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
            AppNavbarTop(
              title: title,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(Routes.friends);
                }
              },
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, PublicProfile p) {
    final colors = context.colors;
    final person = p.person;
    final failed = ref.watch(followFailureProvider) != null;
    final blocks = <Widget>[
      Column(
        children: [
          ExcludeSemantics(
            child: Container(
              width: avatarSize,
              height: avatarSize,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.grey50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.user,
                size: _avatarIconSize,
                color: AppColors.sage500,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Semantics(
            header: true,
            child: Text(
              person.name,
              textAlign: TextAlign.center,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
          ),
          Text(
            detailLineOf(p),
            textAlign: TextAlign.center,
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          if (p.followsMe && !person.isMe) ...[
            const SizedBox(height: AppSpacing.xs),
            const AppBadge(label: followsYouLabel, tone: AppBadgeTone.neutral),
          ],
          const SizedBox(height: AppSpacing.xxs),
          FollowCountsLine(
            followers: p.followers,
            following: p.following,
            onFollowers: () => context.push(Routes.personFollowers(person.id)),
            onFollowing: () => context.push(Routes.personFollowing(person.id)),
          ),
        ],
      ),
      if (person.isMe)
        Text(
          selfNote,
          textAlign: TextAlign.center,
          style: AppTypography.c1.copyWith(color: colors.textSecondary),
        )
      else
        FollowButton(person: person, size: AppButtonSize.large, expand: true),
      if (failed) const FollowFailedAlert(),
      if (ref.watch(mascotOfProvider(person.id)).value case final mascot?)
        MascotCard(
          mascot: mascot,
          title: person.isMe ? myOwlTitle : owlTitleOf(person.name),
        ),
      Row(
        children: [
          Expanded(
            child: _Tile(
              value: '${_countOf(p, SharedKind.reviewer)}',
              label: reviewersLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Tile(
              value: '${_countOf(p, SharedKind.quiz)}',
              label: quizzesLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _Tile(
              value: countNoun(p.bestStreakDays, 'day'),
              label: streakLabel,
            ),
          ),
        ],
      ),
      if (p.works.isEmpty)
        Text(
          emptyOf(person.name),
          textAlign: TextAlign.center,
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        )
      else
        for (final kind in SharedKind.values)
          if (p.works.any((w) => w.kind == kind))
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: sectionTitleOf(kind)),
                const SizedBox(height: AppSpacing.xs),
                for (final work in p.works)
                  if (work.kind == kind)
                    _WorkRow(key: workKeyOf(work), work: work),
              ],
            ),
    ];
    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      itemCount: blocks.length,
      separatorBuilder: (_, _) => const SizedBox(height: gap),
      itemBuilder: (_, i) => blocks[i],
    );
  }

  static int _countOf(PublicProfile p, SharedKind kind) =>
      p.works.where((w) => w.kind == kind).length;
}

/// A shared work on the profile: its glyph, title and "18 pages · CSC126"
/// over "24 likes · 3 comments"; it opens the work's page.
class _WorkRow extends ConsumerWidget {
  const _WorkRow({super.key, required this.work});

  final SharedWork work;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactions = ref.watch(workReactionsProvider(work.code)).value;
    return PlanRow(
      icon: PersonProfileScreen.iconOf(work.kind),
      title: work.title,
      subtitle: PersonProfileScreen.workLineOf(work, reactions),
      subtitleLines: 2,
      onTap: () => context.push(Routes.sharedLink(work.code)),
    );
  }
}

/// A number over its label on Grey-50, as PP1's tiles.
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
