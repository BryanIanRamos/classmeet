import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../data/models/login_reward.dart';
import '../../../../data/models/quiz.dart';
import '../../../../data/models/wallet.dart';
import '../../../profile/application/profile_providers.dart';
import '../../application/play_hub_providers.dart';
import '../../application/play_providers.dart';
import '../widgets/play_hub_continue_banner.dart';
import '../widgets/play_hub_login_rewards.dart';
import '../widgets/play_hub_quiz_row.dart';
import '../widgets/play_hub_quiz_types.dart';
import '../widgets/play_hub_rush_rooms.dart';
import '../widgets/play_hub_section_header.dart';
import '../widgets/play_hub_sheets.dart';
import '../widgets/play_hub_stat_card.dart';

/// Let's play! (frame 122), the Play tab's root: the title, the study-point
/// and talon cards, the daily login rewards, the "Continue your quiz" banner,
/// "Choose your quiz type" and "My quizzes", on a white page above the
/// bottom nav.
///
/// "Choose your quiz type" (D-37) replaces the frame's four game modes:
/// Classic (Standard) and Game mode (Solo Quiz Game, With Friends Quiz Game).
/// Standard opens a sheet of question types, the other two a sheet of their
/// games; the choice opens the quiz's setup in that type or mode.
///
/// The page waits for its data (a loader under the title) and shows an
/// [ErrorState] with a retry when the balances or "My quizzes" fail to load.
/// The login rewards and the banner are extras: each is left out while the
/// page loads, when its data fails and when it is empty (no week, no quiz to
/// continue), and so is "My quizzes" when the user has no quiz (GAP-21: the
/// design has no copy for these states). The quiz types always show. Pull
/// down to refresh; the page also reloads when the user comes back from a page
/// it opened (a quiz moves the points and the best score).
///
/// Which quiz the types play: the banner's, else the newest of "My quizzes"
/// ([playHubQuiz]). With no quiz at all a type card opens the quiz wizard
/// (provisional, GAP-35: the design does not say). The banner has no unfinished
/// attempt to resume (the data names a quiz, not an attempt), so it opens the
/// quiz's setup like everything else.
///
/// Navigation: Standard → its sheet → the setup of that quiz in that question
/// type (123); Solo Quiz Game and With Friends Quiz Game → their sheet → the
/// setup in that mode (Quiz Battle → its coming-soon page, GAP-15); both
/// banner buttons → the setup of
/// the banner's quiz; "View all" → Your quizzes (CS5, the v2 list of the
/// student's quizzes); a quiz row → its setup. The design has no entry to the Mistake Bank (127):
/// it is reachable by its route only (GAP-36). While a page it opened is up,
/// the screen ignores further taps, so a double tap opens one page.
class PlayHubScreen extends ConsumerStatefulWidget {
  const PlayHubScreen({super.key});

  static const title = "Let's play!";
  static const subtitle = 'Make every study session count.';
  static const modesTitle = 'Choose your quiz type';
  static const quizzesTitle = 'My quizzes';
  static const viewAll = 'View all';

  /// Space around the page and between its blocks (spec 122, "Frame 1147":
  /// padding 16, gap 16).
  static const pagePadding = AppSpacing.md;
  static const sectionGap = AppSpacing.md;

  /// Space between the title, the stat cards and the rewards card (spec
  /// "Frame 1166": gap 10).
  static const topGap = 10.0;

  /// Space between the two stat cards (spec "Frame 1157": gap 8).
  static const statGap = AppSpacing.xs;

  /// The line closing the top block: 12 of space above it and a 1 stroke
  /// (spec "Frame 1166": bottom padding 12 and a bottom stroke).
  static const dividerGap = AppSpacing.sm;
  static const dividerThickness = 1.0;

  /// Space between "My quizzes" and its rows, and between the rows (spec
  /// "Frame 1246": gap 12).
  static const quizGap = AppSpacing.sm;

  /// The most quizzes listed under "My quizzes" (the design shows three).
  static const quizLimit = 3;

  /// Space around the loader under the title.
  static const _loaderInset = AppSpacing.xl * 2;

  @override
  ConsumerState<PlayHubScreen> createState() => _PlayHubScreenState();
}

class _PlayHubScreenState extends ConsumerState<PlayHubScreen> {
  /// True while a page opened from here is up (see the class comment).
  bool _opening = false;

  /// Whether the page was on screen at the last change of its surroundings;
  /// null before the first.
  bool? _visible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The tab shell and the navigator turn the tickers off under a tab that is
    // not current and under a page that covers the shell, and back on when
    // the page shows again, however the user got back (back, a Done that goes
    // to the tab, another tab). Points and best scores have moved meanwhile,
    // so the page reloads. A page that left by `go` never completes its
    // push, so showing again also ends the wait for it.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && _visible == false) {
      _opening = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) invalidatePlayHub(ref.invalidate);
      });
    }
    _visible = visible;
  }

  /// Pushes [route]; ignores taps while another page opened from here is up.
  Future<void> _open(String route) async {
    if (_opening) return;
    _opening = true;
    try {
      await context.push<Object?>(route);
    } finally {
      _opening = false;
    }
  }

  Future<void> _refresh() async {
    invalidatePlayHub(ref.invalidate);
    await Future.wait([
      _settled(ref.read(walletProvider.future)),
      _settled(ref.read(myQuizzesProvider.future)),
      _settled(ref.read(continueQuizProvider.future)),
      _settled(ref.read(loginRewardsProvider.future)),
    ]);
  }

  /// Waits for [load]; a failure is shown through the provider's state.
  static Future<void> _settled(Future<Object?> load) async {
    try {
      await load;
    } on Object {
      // The page shows the failure itself (or leaves the section out).
    }
  }

  /// A quiz type card (D-37): with no [quiz] yet, the quiz wizard; else
  /// Standard's sheet of question types, or the sheet of the card's games,
  /// then the setup of [quiz] in the choice (Quiz Battle: its coming-soon
  /// page). Taps wait while the sheet is up.
  Future<void> _choose(PlayHubChoice choice, Quiz? quiz) async {
    if (_opening) return;
    if (quiz == null) return _open(Routes.quizSource);
    _opening = true;
    final String? route;
    try {
      if (choice == PlayHubChoice.standard) {
        final format = await showQuizFormatSheet(context, quizId: quiz.id);
        route = format == null
            ? null
            : Routes.quizSetup(
                quiz.id,
                mode: GameMode.standard.name,
                format: format.name,
              );
      } else {
        final mode = await showGameGroupSheet(context, choice.group);
        route = mode == null
            ? null
            : mode.isDesigned
            ? Routes.quizSetup(quiz.id, mode: mode.name)
            : Routes.quizBattle;
      }
    } finally {
      _opening = false;
    }
    if (route != null && mounted) await _open(route);
  }

  /// A load that failed and has nothing to show.
  static bool _failed(AsyncValue<Object?> load) =>
      load.hasError && !load.hasValue;

  /// A load that has not answered yet, the first time.
  static bool _starting(AsyncValue<Object?> load) =>
      load.isLoading && !load.hasValue && !load.hasError;

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider);
    final quizzes = ref.watch(myQuizzesProvider);
    final continueQuiz = ref.watch(continueQuizProvider);
    final week = ref.watch(loginRewardsProvider);

    // The balances and the quizzes are what the page is for; the rest only
    // decorates it, so the page waits for it all but fails on those two.
    final Widget body;
    if (_failed(wallet) || _failed(quizzes)) {
      body = ErrorState(onRetry: _refresh);
    } else if ([wallet, quizzes, continueQuiz, week].any(_starting)) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: PlayHubScreen._loaderInset),
        child: Center(child: AppLoader()),
      );
    } else {
      body = _Sections(
        wallet: wallet.requireValue,
        quizzes: quizzes.requireValue,
        continueQuiz: continueQuiz.value,
        week: week.value,
        onOpen: _open,
        onChoose: _choose,
      );
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            // Pulling works even when everything fits.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(PlayHubScreen.pagePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Title(),
                const SizedBox(height: PlayHubScreen.topGap),
                body,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Let's play!" over its caption (spec 122, "Frame 1176"): S1 and B3, 48 tall.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            PlayHubScreen.title,
            style: AppTypography.s1.copyWith(color: colors.textPrimary),
          ),
        ),
        Text(
          PlayHubScreen.subtitle,
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// Everything under the title once the data is in.
class _Sections extends StatelessWidget {
  const _Sections({
    required this.wallet,
    required this.quizzes,
    required this.continueQuiz,
    required this.week,
    required this.onOpen,
    required this.onChoose,
  });

  final Wallet wallet;
  final List<Quiz> quizzes;
  final Quiz? continueQuiz;
  final LoginRewardWeek? week;

  /// Opens a route (and reloads the page when the user comes back).
  final ValueChanged<String> onOpen;

  /// A quiz type card for a quiz (null: none yet).
  final void Function(PlayHubChoice choice, Quiz? quiz) onChoose;

  @override
  Widget build(BuildContext context) {
    final rewards = week;
    final banner = continueQuiz;
    final target = playHubQuiz(banner, quizzes);
    final listed = quizzes.take(PlayHubScreen.quizLimit);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PlayHubStatCard(
                  tone: PlayHubStatTone.points,
                  value: wallet.studyPoints,
                ),
              ),
              const SizedBox(width: PlayHubScreen.statGap),
              Expanded(
                child: PlayHubStatCard(
                  tone: PlayHubStatTone.talons,
                  value: wallet.talons,
                ),
              ),
            ],
          ),
        ),
        if (rewards != null && rewards.days.isNotEmpty) ...[
          const SizedBox(height: PlayHubScreen.topGap),
          PlayHubLoginRewards(week: rewards),
        ],
        const SizedBox(height: PlayHubScreen.dividerGap),
        const SizedBox(
          height: PlayHubScreen.dividerThickness,
          child: ColoredBox(color: AppColors.grey200),
        ),
        if (banner != null) ...[
          const SizedBox(height: PlayHubScreen.sectionGap),
          PlayHubContinueBanner(
            quiz: banner,
            onPlay: () => onOpen(Routes.quizSetup(banner.id)),
          ),
        ],
        const SizedBox(height: PlayHubScreen.sectionGap),
        PlayHubSectionHeader(
          title: PlayHubScreen.modesTitle,
          trailing: countNoun(PlayHubChoice.values.length, 'type'),
        ),
        const SizedBox(height: PlayHubScreen.sectionGap),
        PlayHubQuizTypes(onSelect: (choice) => onChoose(choice, target)),
        if (quizzes.isNotEmpty) ...[
          const SizedBox(height: PlayHubScreen.sectionGap),
          PlayHubSectionHeader(
            title: PlayHubScreen.quizzesTitle,
            trailing: PlayHubScreen.viewAll,
            onTrailingTap: () => onOpen(Routes.studyQuizzes),
          ),
          for (final quiz in listed) ...[
            const SizedBox(height: PlayHubScreen.quizGap),
            PlayHubQuizRow(
              key: ValueKey('play-hub-quiz-${quiz.id}'),
              quiz: quiz,
              onTap: () => onOpen(Routes.quizSetup(quiz.id)),
            ),
          ],
        ],
        // Rooms with friends (D-36, D-37, not in frame 122, so after it): join
        // with a code, and invites.
        const SizedBox(height: PlayHubScreen.sectionGap),
        PlayHubRushRooms(onOpen: onOpen),
      ],
    );
  }
}
