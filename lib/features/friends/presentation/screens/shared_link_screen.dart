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
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/sharing.dart';
import '../../application/people_providers.dart';
import '../../application/sharing_providers.dart';
import '../../application/work_feedback_providers.dart';
import '../widgets/follow_failed_alert.dart';
import '../widgets/owner_card.dart';
import '../widgets/work_comments_section.dart';
import '../widgets/work_like_button.dart';

/// A shared quiz link's preview (v2 CF15, `/friends/link/:code`): what a
/// friend sees on opening the link, from "See what friends see" on the
/// share sheet (CF14). The design is the web page behind the link; the app
/// shows it in the app only (INC-53), with a back button.
///
/// The link, a cover, "Bryan challenged you: …" with the quiz (or "Bryan shared a
/// quiz: …" without challenge mode), "20 questions · score to beat:
/// 17/20", "Play now · no account needed" (→ the quiz's setup), "Get the
/// app to save your score" (the store, for friends without the app: here a
/// note, GAP-69), "Top players" (left out when the ranking is hidden) and
/// "Made with ClassMeet" at the foot. A private quiz or an unknown code
/// can't be opened.
///
/// A reviewer's link (D-35) reads "Ara Matias shared a reviewer: …",
/// "18 pages · CSC126", "Read now · no account needed" (→ the reader) and
/// "Get the app to keep this reviewer". Under the title an [OwnerCard]
/// credits whoever made it, with Follow; a follow that fails shows a
/// [FollowFailedAlert] under it. A deck's reads "Study now" and "Get the app
/// to keep these flashcards".
///
/// Likes and comments (D-43): a [WorkLikeButton] under the line (the
/// owner sees the count only), and [WorkCommentsSection] after the buttons
/// and Top players, where anyone who can open the work comments and
/// replies.
///
/// Lo-fi kit → tokens (INC-96): the link a Grey-50 r8 strip (drawn r10)
/// in B4 Grey-500, the cover 150 Sage-100 r12 with a quiz glyph (drawn an
/// image placeholder), title S1 (drawn 20/700), line B3 Grey-500, Large
/// buttons (48; drawn 50/53), "Top players" a SectionHeader, player rows
/// [LinkPlayerRow], the foot C1 bold Grey-500.
class SharedLinkScreen extends ConsumerStatefulWidget {
  const SharedLinkScreen({super.key, required this.code});

  final String code;

  static const playLabel = 'Play now · no account needed';
  static const readLabel = 'Read now · no account needed';
  static const studyLabel = 'Study now · no account needed';
  static const getAppLabel = 'Get the app to save your score';
  static const getAppReviewerLabel = 'Get the app to keep this reviewer';
  static const getAppDeckLabel = 'Get the app to keep these flashcards';
  static const getAppNote =
      'Friends without ClassMeet get the app from here. You have it already.';
  static const playersTitle = 'Top players';
  static const footer = 'Made with ClassMeet';
  static const unknownTitle = "This link doesn't open";
  static const unknownMessage = 'It may be private now, or the code is wrong.';

  /// Height of the cover.
  static const coverHeight = 150.0;
  static const _coverGlyphSize = 40.0;

  /// "Bryan challenged you: Intro to Computing Quiz", "Ara Matias shared a
  /// reviewer: Data Structures and Algorithms", "Ara Dela Cruz shared
  /// flashcards: Operating System Terms".
  static String titleOf(SharedLinkPreview p) => p.scoreToBeat == null
      ? '${p.owner.name} shared ${_whatOf(p.kind)}: ${p.title}'
      : '${p.owner.name} challenged you: ${p.title}';

  /// "a quiz", "a reviewer", "flashcards".
  static String _whatOf(SharedKind kind) => switch (kind) {
    SharedKind.flashcards => kind.label.toLowerCase(),
    SharedKind.quiz || SharedKind.reviewer => 'a ${kind.label.toLowerCase()}',
  };

  /// "20 questions · score to beat: 17/20", "18 pages · CSC126".
  static String lineOf(SharedLinkPreview p) => [
    countNoun(p.itemCount, p.kind.unit),
    if (p.scoreToBeat case final best?)
      'score to beat: $best/${p.itemCount}'
    else if (p.kind != SharedKind.quiz && p.classCode.isNotEmpty)
      p.classCode,
  ].join(' · ');

  /// The cover's glyph.
  static IconData coverIconOf(SharedLinkPreview p) => switch (p.kind) {
    SharedKind.quiz when p.scoreToBeat != null => AppIcons.trophy,
    SharedKind.quiz => AppIcons.notebookPen,
    SharedKind.reviewer => AppIcons.bookOpen,
    SharedKind.flashcards => AppIcons.layers,
  };

  /// The main button: Play, Read or Study.
  static String openLabelOf(SharedKind kind) => switch (kind) {
    SharedKind.quiz => playLabel,
    SharedKind.reviewer => readLabel,
    SharedKind.flashcards => studyLabel,
  };

  /// The "Get the app" button.
  static String getAppLabelOf(SharedKind kind) => switch (kind) {
    SharedKind.quiz => getAppLabel,
    SharedKind.reviewer => getAppReviewerLabel,
    SharedKind.flashcards => getAppDeckLabel,
  };

  /// The key of the work's Like.
  static const likeKey = ValueKey('shared-link-like');

  /// Where the main button goes.
  static String openRouteOf(SharedLinkPreview p) => switch (p.kind) {
    SharedKind.quiz => Routes.quizSetup(p.itemId),
    SharedKind.reviewer => Routes.reader(p.itemId),
    SharedKind.flashcards => Routes.flashcards(p.itemId),
  };

  @override
  ConsumerState<SharedLinkScreen> createState() => _SharedLinkScreenState();
}

class _SharedLinkScreenState extends ConsumerState<SharedLinkScreen> {
  var _getAppTapped = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.friendsTab('shared'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(linkPreviewProvider(widget.code));
    final Widget body;
    if (view.value case final preview?) {
      body = _content(context, preview);
    } else if (view.hasError && !view.isLoading) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ErrorState(
          title: SharedLinkScreen.unknownTitle,
          message: SharedLinkScreen.unknownMessage,
          onRetry: () => ref.invalidate(linkPreviewProvider(widget.code)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, SharedLinkPreview preview) {
    final colors = context.colors;
    final reactions = ref.watch(workReactionsProvider(preview.code)).value;
    final liking = ref
        .watch(workFeedbackControllerProvider(preview.code))
        .busy
        .contains(WorkFeedbackState.likeAction);
    final blocks = <Widget>[
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        child: Text(
          preview.link,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.b4.copyWith(color: colors.textSecondary),
        ),
      ),
      Container(
        height: SharedLinkScreen.coverHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.sage100,
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Icon(
          SharedLinkScreen.coverIconOf(preview),
          size: SharedLinkScreen._coverGlyphSize,
          color: AppColors.plume500,
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              SharedLinkScreen.titleOf(preview),
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            SharedLinkScreen.lineOf(preview),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
          if (reactions != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: WorkLikeButton(
                key: SharedLinkScreen.likeKey,
                likes: reactions.likes,
                liked: reactions.likedByMe,
                // The owner sees the count; they can't like their own.
                onPressed: reactions.isMine || liking
                    ? null
                    : () => ref
                          .read(
                            workFeedbackControllerProvider(
                              preview.code,
                            ).notifier,
                          )
                          .toggleLike(reactions),
              ),
            ),
          ],
        ],
      ),
      OwnerCard(owner: preview.owner),
      if (ref.watch(followFailureProvider) != null) const FollowFailedAlert(),
      AppButton(
        label: SharedLinkScreen.openLabelOf(preview.kind),
        expand: true,
        onPressed: () => context.push(SharedLinkScreen.openRouteOf(preview)),
      ),
      AppButton(
        label: SharedLinkScreen.getAppLabelOf(preview.kind),
        style: AppButtonStyle.outline,
        expand: true,
        onPressed: () => setState(() => _getAppTapped = true),
      ),
      if (_getAppTapped)
        Semantics(
          liveRegion: true,
          child: Text(
            SharedLinkScreen.getAppNote,
            textAlign: TextAlign.center,
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
        ),
      if (preview.topPlayers.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: SharedLinkScreen.playersTitle),
            const SizedBox(height: AppSpacing.xs),
            for (final player in preview.topPlayers)
              LinkPlayerRow(player: player),
          ],
        ),
      WorkCommentsSection(code: preview.code, owner: preview.owner),
    ];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverList.list(
            children: [
              for (final (i, block) in blocks.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                block,
              ],
            ],
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Text(
                SharedLinkScreen.footer,
                textAlign: TextAlign.center,
                style: AppTypography.c1Bold.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A row of CF15's "Top players": "#1", an avatar, the name over the time,
/// and the score at the end.
class LinkPlayerRow extends StatelessWidget {
  const LinkPlayerRow({super.key, required this.player});

  final LinkPlayer player;

  /// Size of the avatar.
  static const avatarSize = 32.0;
  static const _glyphSize = 18.0;

  /// "4:12".
  static String timeOf(Duration time) {
    final seconds = time.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${time.inMinutes}:$seconds';
  }

  /// "19/20".
  static String scoreOf(LinkPlayer p) => '${p.correct}/${p.total}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label:
          '#${player.rank}, ${player.name}, ${timeOf(player.time)}, '
          '${scoreOf(player)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Text(
              '#${player.rank}',
              style: AppTypography.b3Bold.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              width: avatarSize,
              height: avatarSize,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.sage100,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.user,
                size: _glyphSize,
                color: AppColors.plume500,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.b4.copyWith(color: colors.textPrimary),
                  ),
                  Text(
                    timeOf(player.time),
                    style: AppTypography.c2.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              scoreOf(player),
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
