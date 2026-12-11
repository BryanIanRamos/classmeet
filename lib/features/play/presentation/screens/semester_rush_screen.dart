import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../application/semester_rush_controller.dart';
import '../widgets/rush_board.dart';
import '../widgets/rush_copy.dart';
import '../widgets/rush_panels.dart';
import '../widgets/rush_question_view.dart';
import '../widgets/rush_results_view.dart';

/// Semester Rush (D-34), ClassMeet's own study board game with no Figma
/// frame: the board with the standings in its middle and, under it, the
/// step the match waits on (the user's turn, a rival to pick, an event
/// card, the Canteen, the turn's summary). A question takes the whole
/// page; the end shows the results.
class SemesterRushScreen extends ConsumerStatefulWidget {
  const SemesterRushScreen({super.key, required this.setup});

  final RushSetup setup;

  static const closeLabel = 'Leave the match';

  /// The board takes at most this share of the page's height, so the
  /// step under it shows too.
  static const boardShare = 0.5;

  @override
  ConsumerState<SemesterRushScreen> createState() => _SemesterRushState();
}

class _SemesterRushState extends ConsumerState<SemesterRushScreen> {
  /// Ticks the question timers; the controller ignores it otherwise.
  Timer? _clock;

  SemesterRushController get _controller =>
      ref.read(semesterRushControllerProvider(widget.setup).notifier);

  @override
  void initState() {
    super.initState();
    if (ref.read(semesterRushClockProvider)) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        _controller.tick();
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = semesterRushControllerProvider(widget.setup);
    final view = ref.watch(provider);
    final s = view.value;
    final colors = context.colors;

    final Widget body;
    if (s != null) {
      body = switch (s.phase) {
        RushPhase.unplayable => const Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: EmptyState(
              title: RushCopy.unplayableTitle,
              message: RushCopy.unplayableBody,
            ),
          ),
        ),
        RushPhase.finished => _Scroll(
          key: const ValueKey('rush-results'),
          child: RushResultsView(
            state: s,
            onPlayAgain: _controller.restart,
            onDone: _close,
          ),
        ),
        RushPhase.answering || RushPhase.revealed => _Scroll(
          key: ValueKey(('rush-question', s.match.log.length, s.ask?.kind)),
          child: RushQuestionView(
            state: s,
            onAnswer: _controller.answer,
            onType: _controller.type,
            onSubmit: _controller.submit,
            onNotes: _controller.useNotes,
            onContinue: _controller.next,
          ),
        ),
        _ => _Board(state: s, controller: _controller),
      };
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _close,
                    tooltip: SemesterRushScreen.closeLabel,
                    icon: Icon(AppIcons.x, color: colors.textSecondary),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        RushCopy.title,
                        textAlign: TextAlign.center,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  // Balances the close button, so the title stays centred.
                  const SizedBox(width: kMinInteractiveDimension),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _Scroll extends StatelessWidget {
  const _Scroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xs,
      AppSpacing.md,
      AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
    ),
    child: child,
  );
}

/// The board, the user's items, and the step under them.
class _Board extends StatelessWidget {
  const _Board({required this.state, required this.controller});

  final RushState state;
  final SemesterRushController controller;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final Widget step = switch (s.phase) {
      RushPhase.choosing => RushChoosePanel(
        state: s,
        onUse: controller.useItem,
        onChoose: controller.choose,
      ),
      RushPhase.picking => RushPickPanel(
        state: s,
        onPick: controller.pickPlayer,
      ),
      RushPhase.event => RushEventPanel(
        card: s.card!,
        onContinue: controller.next,
      ),
      RushPhase.shopping => RushShopPanel(
        state: s,
        onBuy: controller.buy,
        onBuyCredit: controller.buyCredit,
        onLeave: controller.leaveCanteen,
      ),
      _ => RushSummaryPanel(state: s, onContinue: controller.next),
    };
    return LayoutBuilder(
      builder: (context, constraints) => _Scroll(
        key: ValueKey(('rush-board', s.phase)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RushBoardView(
              match: s.match,
              maxExtent: constraints.maxHeight * SemesterRushScreen.boardShare,
              center: RushStandings(match: s.match),
            ),
            const SizedBox(height: AppSpacing.sm),
            RushItemsLine(items: s.me.items),
            const SizedBox(height: AppSpacing.sm),
            step,
          ],
        ),
      ),
    );
  }
}
