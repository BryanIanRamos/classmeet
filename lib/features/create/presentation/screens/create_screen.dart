import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/router/app_bottom_nav.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/layout/screen_background.dart';
import '../../../../data/models/create.dart';
import '../../../profile/application/profile_providers.dart';
import '../../application/create_providers.dart';
import '../widgets/create_credits_card.dart';
import '../widgets/create_draft_card.dart';
import '../widgets/create_talon_pill.dart';
import '../widgets/create_tool_route.dart';
import '../widgets/create_tool_row.dart';

/// Create (frame 121): the talon balance and what talons buy, every tool with
/// its cost, and the unfinished drafts, on the doodle background above the
/// bottom nav.
///
/// The header holds "Create" with its caption, the talon pill (hidden while
/// the wallet loads or fails) and the Sky-50 "Your talon credits" note, closed
/// by a Grey-200 line. Under it come the six tool rows and, when there are
/// drafts, "Continue creating" with the draft count and a card per draft. The
/// tools are static, so the page never waits: the drafts section is hidden
/// while its data loads, when it fails and when it is empty (GAP-21: the design
/// has no copy for these). Pull down to refresh; the page also reloads the
/// balance and the drafts when the user comes back from a page it opened.
///
/// The page has no back bar. The bottom nav shows the open "x" and no
/// selected tab: "x" closes the page (back to what is under it, or Home for a
/// deep link) and a tab goes to that tab's root.
///
/// Navigation: the pill opens the talon credits; Quizzes opens the quiz wizard
/// and every other tool its own page, or "coming soon" until it is built
/// (GAP-14, see [createToolRoute]);
/// a draft opens the same page as its tool (GAP: drafts cannot be resumed yet).
/// While a page it opened is up, the screen ignores further taps, so a double
/// tap opens one page.
///
/// The frame is 785 tall under the status bar at 428, so a shorter phone
/// scrolls the content; the nav stays.
class CreateScreen extends ConsumerStatefulWidget {
  const CreateScreen({super.key});

  /// Space around the page and between its blocks (spec 121, "Frame 1148":
  /// padding 16, gap 16).
  static const pagePadding = AppSpacing.md;
  static const sectionGap = AppSpacing.md;

  /// Space between the tool rows, and between "Continue creating" and its
  /// cards (spec: "Frame 1245" and "Frame 1246": gap 12).
  static const rowGap = AppSpacing.sm;

  /// Space between the title row and the credits note (spec "Frame 1166": gap
  /// 10), and between the note and the line under it (bottom padding 12).
  static const headerGap = 10.0;
  static const dividerGap = AppSpacing.sm;

  /// Thickness of the line closing the header (spec: a 1 stroke).
  static const dividerThickness = 1.0;

  /// Space between a heading and the text beside it (spec: gap 10).
  static const inlineGap = 10.0;

  /// Space between the title block and the talon pill (the spec has none; a
  /// narrow phone needs it).
  static const pillGap = AppSpacing.xs;

  static const title = 'Create';
  static const subtitle = 'Turn your lessons easier to study.';
  static const continueTitle = 'Continue creating';

  @override
  ConsumerState<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends ConsumerState<CreateScreen> {
  /// True while a page opened from here is up (see the class comment).
  bool _opening = false;

  /// Pushes [route]. When the user comes back, the page reloads what it shows.
  Future<void> _open(String route) async {
    if (_opening) return;
    _opening = true;
    try {
      await context.push<Object?>(route);
    } finally {
      _opening = false;
    }
    if (mounted) invalidateCreate(ref.invalidate);
  }

  Future<void> _refresh() async {
    invalidateCreate(ref.invalidate);
    await Future.wait([
      _settled(ref.read(walletProvider.future)),
      _settled(ref.read(draftsProvider.future)),
    ]);
  }

  /// Waits for [load]; a failure is shown through the provider's state (the
  /// pill and the drafts hide).
  static Future<void> _settled(Future<Object?> load) async {
    try {
      await load;
    } on Object {
      // Nothing to show: the page has no error state of its own.
    }
  }

  /// The "x": back to what is under the page, or Home when nothing is (a deep
  /// link).
  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final talons = ref.watch(walletProvider).value?.talons;
    final drafts = ref.watch(draftsProvider).value ?? const <Draft>[];
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: ScreenBackground(
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    // Pulling works even when everything fits.
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(CreateScreen.pagePadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(
                          talons: talons,
                          onPillTap: () => _open(Routes.talonCredits),
                        ),
                        const SizedBox(height: CreateScreen.sectionGap),
                        _Tools(onOpen: (tool) => _open(createToolRoute(tool))),
                        if (drafts.isNotEmpty) ...[
                          const SizedBox(height: CreateScreen.sectionGap),
                          _ContinueCreating(
                            drafts: drafts,
                            onOpen: (draft) =>
                                _open(createToolRoute(draft.tool)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AppBottomNav(
              // "x" is open, so no tab is selected whatever the index is.
              currentIndex: 0,
              onTabSelected: (index) => context.go(_tabRoute(index)),
              createOpen: true,
              onCreatePressed: _close,
            ),
          ],
        ),
      ),
    );
  }

  /// The root of the tab at [index] of the bottom nav.
  static String _tabRoute(int index) => switch (AppBottomNavTab.values[index]) {
    AppBottomNavTab.home => Routes.home,
    AppBottomNavTab.study => Routes.study,
    AppBottomNavTab.play => Routes.play,
    AppBottomNavTab.friends => Routes.friends,
  };
}

/// "Create" with its caption and the talon pill, the credits note, and the
/// line under it (spec 121, "Frame 1166").
class _Header extends StatelessWidget {
  const _Header({required this.talons, required this.onPillTap});

  /// The talon balance; null hides the pill.
  final int? talons;
  final VoidCallback onPillTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final balance = talons;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      CreateScreen.title,
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    CreateScreen.subtitle,
                    style: AppTypography.b3.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (balance != null) ...[
              const SizedBox(width: CreateScreen.pillGap),
              CreateTalonPill(talons: balance, onTap: onPillTap),
            ],
          ],
        ),
        const SizedBox(height: CreateScreen.headerGap),
        const CreateCreditsCard(),
        const SizedBox(height: CreateScreen.dividerGap),
        const SizedBox(
          height: CreateScreen.dividerThickness,
          child: ColoredBox(color: AppColors.grey200),
        ),
      ],
    );
  }
}

/// The six tool rows, 12 apart (spec 121, "Frame 1245").
class _Tools extends StatelessWidget {
  const _Tools({required this.onOpen});

  final ValueChanged<CreateTool> onOpen;

  @override
  Widget build(BuildContext context) {
    // "free today" is Sprout-500 on this screen (Talon-500 in the sheet).
    final freeToday = context.colors.textSuccess;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final tool in CreateTool.values) ...[
          if (tool.index > 0) const SizedBox(height: CreateScreen.rowGap),
          CreateToolRow(
            key: ValueKey('create-tool-${tool.name}'),
            tool: tool,
            freeTodayColor: freeToday,
            onTap: () => onOpen(tool),
          ),
        ],
      ],
    );
  }
}

/// "Continue creating" with the draft count, and a card per draft (spec 121,
/// "Frame 1246").
class _ContinueCreating extends StatelessWidget {
  const _ContinueCreating({required this.drafts, required this.onOpen});

  final List<Draft> drafts;
  final ValueChanged<Draft> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  CreateScreen.continueTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.b2.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            const SizedBox(width: CreateScreen.inlineGap),
            Text(
              countNoun(drafts.length, 'draft'),
              maxLines: 1,
              style: AppTypography.b3.copyWith(
                color: colors.textSecondaryAccent,
              ),
            ),
          ],
        ),
        for (final draft in drafts) ...[
          const SizedBox(height: CreateScreen.rowGap),
          CreateDraftCard(
            key: ValueKey('create-draft-${draft.id}'),
            draft: draft,
            onTap: () => onOpen(draft),
          ),
        ],
      ],
    );
  }
}
