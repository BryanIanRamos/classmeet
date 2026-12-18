import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_item.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/navigation/app_tabs.dart';
import '../../../../data/models/material.dart';
import '../../../../data/models/reader.dart';
import '../../../friends/application/sharing_providers.dart';
import '../../../friends/presentation/widgets/share_sheet.dart';
import '../../application/reader_controller.dart';
import '../widgets/explain_sheet.dart';
import '../widgets/reader_listen_view.dart';
import '../widgets/reader_owner_credit.dart';
import '../widgets/reader_read_view.dart';
import '../widgets/reader_title_block.dart';
import '../widgets/reader_visual_view.dart';
import 'reader_quiz_start_screen.dart';

/// The reader's modes, in tab order. [tab] is the `?tab=` value of the route.
enum ReaderMode {
  read('Read', 'read'),
  visual('Visual', 'visual'),
  listen('Listen', 'listen'),
  summary('Summary', 'summary');

  const ReaderMode(this.label, this.tab);
  final String label;
  final String tab;

  /// The mode for a `?tab=` value; Read for none or an unknown one.
  static ReaderMode fromTab(String? tab) =>
      values.where((m) => m.tab == tab).firstOrNull ?? read;
}

/// The reviewer reader (frames 87–89): a back bar with "Week 1: Computer
/// Basics", the title block (title, class, progress, "40% read") and the mode
/// tabs Read / Visual / Listen / Summary over the mode's view.
///
/// The title block and the tabs stay put; each mode scrolls on its own. The
/// route's `?tab=` picks the first mode; switching tabs later does not change
/// the URL. Summary is a page of its own (CS10, [ReaderSummaryScreen]): its
/// tab opens it over the reader and the selected tab stays (a `?tab=summary`
/// link redirects to it).
///
/// In Read mode the toolbar over a picked sentence opens "Explain simply"
/// (91) for Explain, the reviewer's worked example (CS11,
/// [WorkedExampleScreen]) for Example, starts a quick practice question on
/// the sentence for Quiz me (RQ1, [ReaderQuizStartScreen]), or saves a
/// highlight.
///
/// A reviewer the student wrote has an edit action on the bar (D-41: the
/// reviewer editor). A reviewer the student made has a share action on the
/// bar (D-35): it
/// opens "Share reviewer" ([ShareSheet]); others' reviewers have none, and
/// credit their maker under the title block instead ("By Ara Matias",
/// [ReaderOwnerCredit], → their profile).
///
/// Loading shows a loader; a failed load (or an unknown material) an
/// [ErrorState] whose retry loads it again.
///
/// Sizes (spec 87): the content is 16 from the sides and 16 below the bar;
/// 8 between the title block and the tab row, whose pills are 32 high with 8
/// above and below. The pills share the width; when their labels cannot fit
/// (a 360 screen, a large text scale) they hug them and scroll sideways. The
/// spec spaces them 10 apart; AppTabs' pill style uses 8.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.materialId, this.tab});

  final String materialId;
  final String? tab;

  static const shareLabel = 'Share reviewer';

  /// "Edit reviewer" on a reviewer the student wrote (D-41).
  static const editLabel = 'Edit reviewer';
  static const editKey = ValueKey('reader-edit');
  static const shareKey = ValueKey('reader-share');

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late ReaderMode _mode = switch (ReaderMode.fromTab(widget.tab)) {
    ReaderMode.summary => ReaderMode.read,
    final mode => mode,
  };

  void _selectMode(ReaderMode mode) {
    if (mode == ReaderMode.summary) {
      unawaited(context.push(Routes.readerSummary(widget.materialId)));
    } else {
      setState(() => _mode = mode);
    }
  }

  /// Page padding around the content (spec "Frame 1147": 16).
  static const _pagePadding = AppSpacing.md;

  /// Space between the title block and the tab row.
  static const _blockGap = AppSpacing.xs;

  /// Space above and below the pills in the tab row.
  static const _tabRowPadding = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final provider = readerControllerProvider(widget.materialId);
    final reader = ref.watch(provider);
    final material = reader.value?.material;
    final title = material?.weekTitle ?? '';
    // Only the student's own reviewers have share settings.
    final canShare =
        material != null &&
        ref.watch(shareSettingsProvider(widget.materialId)).hasValue;

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(
              title: title,
              onBack: () => Navigator.maybePop(context),
              trailing: [
                if (material != null &&
                    material.source == MaterialSource.written &&
                    material.ownerId == null)
                  AppNavbarItem.icon(
                    key: ReaderScreen.editKey,
                    icon: AppIcons.squarePen,
                    semanticLabel: ReaderScreen.editLabel,
                    onTap: () =>
                        context.push(Routes.editReviewer(widget.materialId)),
                  ),
                if (canShare)
                  AppNavbarItem.icon(
                    key: ReaderScreen.shareKey,
                    icon: AppIcons.share2,
                    semanticLabel: ReaderScreen.shareLabel,
                    onTap: () => showShareSheet(context, widget.materialId),
                  ),
              ],
            ),
            Expanded(
              child: reader.hasError && !reader.isLoading
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(_pagePadding),
                        child: ErrorState(
                          onRetry: () => ref.invalidate(provider),
                        ),
                      ),
                    )
                  : switch (reader.value) {
                      final value? => _loaded(value),
                      null => const Center(child: AppLoader()),
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget _loaded(ReaderState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _pagePadding,
        _pagePadding,
        _pagePadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReaderTitleBlock(
            title: state.material.title,
            subtitle: state.classLabel,
            readFraction: state.readFraction,
          ),
          if ((state.material.ownerId, state.material.createdBy) case (
            final ownerId?,
            final name?,
          ))
            ReaderOwnerCredit(ownerId: ownerId, ownerName: name),
          const SizedBox(height: _blockGap),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: _tabRowPadding),
            child: _ModeTabs(selected: _mode, onChanged: _selectMode),
          ),
          Expanded(child: _modeView(state)),
        ],
      ),
    );
  }

  Widget _modeView(ReaderState state) {
    return switch (_mode) {
      // Summary never shows in place: its tab opens CS10.
      ReaderMode.read || ReaderMode.summary => ReaderReadView(
        state: state,
        onAction: _onAction,
        onDismissError: () => ref
            .read(readerControllerProvider(widget.materialId).notifier)
            .dismissHighlightError(),
      ),
      ReaderMode.visual => ReaderVisualView(materialId: widget.materialId),
      ReaderMode.listen => ReaderListenView(materialId: widget.materialId),
    };
  }

  /// Completes when the explain sheet closes; at once for the others.
  Future<void> _onAction(ExplainAction action, ReaderPick pick) async {
    switch (action) {
      case ExplainAction.explain:
        await showExplainSheet(
          context,
          materialId: widget.materialId,
          text: pick.text,
        );
      case ExplainAction.example:
        unawaited(context.push(Routes.readerExample(widget.materialId)));
      case ExplainAction.quizMe:
        unawaited(
          context.push(Routes.readerQuizMe(widget.materialId, text: pick.text)),
        );
      case ExplainAction.highlight:
        await ref
            .read(readerControllerProvider(widget.materialId).notifier)
            .highlight(
              sectionId: pick.sectionId,
              start: pick.range.start,
              end: pick.range.end,
              text: pick.text,
            );
    }
  }
}

/// Read / Visual / Listen / Summary as [AppTabsStyle.pill] tabs that share
/// the width, or hug their labels and scroll when a label would not fit.
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.selected, required this.onChanged});

  final ReaderMode selected;
  final ValueChanged<ReaderMode> onChanged;

  @override
  Widget build(BuildContext context) {
    const style = AppTabsStyle.pill;
    final scaler = MediaQuery.textScalerOf(context);
    final widest = ReaderMode.values
        .map((m) {
          final painter = TextPainter(
            text: TextSpan(text: m.label, style: style.textStyle),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        })
        .reduce((a, b) => a > b ? a : b);
    final count = ReaderMode.values.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final share =
            (constraints.maxWidth - style.gap * (count - 1)) / count -
            2 * style.horizontalPadding;
        return AppTabs(
          style: style,
          scrollable: share < widest,
          selectedIndex: selected.index,
          onChanged: (i) => onChanged(ReaderMode.values[i]),
          tabs: [for (final m in ReaderMode.values) AppTabItem(label: m.label)],
        );
      },
    );
  }
}
