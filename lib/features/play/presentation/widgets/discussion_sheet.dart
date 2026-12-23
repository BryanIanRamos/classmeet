import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/comment.dart';
import '../../application/discussion_controller.dart';
import 'discussion_composer.dart';
import 'discussion_filter_chips.dart';
import 'discussion_list.dart';

/// Opens the discussion sheet (frame 128) over the question [questionId] and
/// completes when it is gone. With [focusComposer] the composer is focused (and
/// the keyboard up) as the sheet opens, for Reply.
///
/// The sheet can be dismissed by dragging it down, by a tap on the scrim and by
/// the back key. Report on a comment calls [onReport] with it: the sheet stays
/// open under the page that opens.
Future<void> showDiscussionSheet(
  BuildContext context, {
  required String questionId,
  required ValueChanged<Comment> onReport,
  bool focusComposer = false,
}) {
  return showAppSheet<void>(
    context,
    builder: (_) => DiscussionSheet(
      questionId: questionId,
      onReport: onReport,
      focusComposer: focusComposer,
    ),
  );
}

/// The class discussion of a question (frame 128): "Class discussion" (S1)
/// over "13 comments" (C3 Grey-500), the filter chips All / Most helpful / From
/// creator, the comments, and, pinned at the bottom, the composer and its note.
///
/// An [AppSheet]: its grabber and panel, the title, chips and comments (12
/// apart) scrolling as one column in the content, the composer in the footer.
/// The sheet is as tall as its content, up to 928 of the design's 1076 (the
/// frame, "Frame 1237"), so the page's bar stays visible over the scrim, and it
/// rides above the keyboard. A failure notice (a comment that could not be
/// posted, or a Helpful mark that failed) sits above the composer; together
/// they take what the sheet has left after its panel and a strip for the title
/// ([contentFloor]) and scroll beyond it (composer first), so a small screen
/// with the keyboard up does not overflow.
///
/// The count under the title is the discussion's, not the chosen chip's list
/// (INC-37: 128 says "24 comments" and 126 "(13)"; the sample has 13, INC-5).
/// It is blank until All has loaded. Reply on a comment focuses the composer:
/// no reply thread is designed (GAP-40). The composer sits in the AppSheet
/// footer, 24 from the sides (the design: 20, no fade of the comments into it,
/// and the title and chips scroll away with the comments: INC-40). The copy of
/// the list's states is provisional (GAP-21), and so are the failure notices;
/// the design has no limit or counter for the comment either (GAP-42).
///
/// All state is in [discussionControllerProvider] and [helpfulMarksProvider];
/// the text field and its focus are owned here.
class DiscussionSheet extends ConsumerStatefulWidget {
  const DiscussionSheet({
    super.key,
    required this.questionId,
    required this.onReport,
    this.focusComposer = false,
  });

  final String questionId;
  final ValueChanged<Comment> onReport;

  /// Focus the composer as the sheet opens.
  final bool focusComposer;

  static const title = 'Class discussion';

  /// The sheet's height in the design, and the frame it sits in (spec 128:
  /// "Frame 1237" is 928 tall in the 1076 tall frame).
  static const designHeight = 928.0;
  static const frameHeight = 1076.0;

  /// The tallest the sheet gets, as a share of the screen's height.
  static const heightFactor = designHeight / frameHeight;

  /// Space between the title, the chips and the comments (spec 128: 12).
  static const gap = AppSpacing.sm;

  /// The title block's height (spec 128, "Frame 1284": S1 over C3, 28 + 14).
  static const titleHeight = 42.0;

  /// The room the content keeps when the composer is given the rest: the title
  /// block and the gap under it.
  static const contentFloor = titleHeight + gap;

  /// What the [AppSheet] panel takes around its content and footer (apart from
  /// the bottom safe-area inset): its padding above and below, the grabber row
  /// with the gap under it, and the gap and padding above and below the footer.
  static const panelChrome =
      AppSheet.padding * 2 +
      AppSheet.grabberRowHeight +
      AppSheet.contentGap +
      AppSheet.gap +
      AppSheet.footerPadding * 2 +
      AppSheet.gap;

  /// Titles of the failure notices above the composer (provisional, GAP-42).
  static const postFailedTitle = "Couldn't post your comment";
  static const markFailedTitle = "Couldn't mark it helpful";
  static const retryLabel = 'Try again';

  /// How long the list takes to scroll back to its top after a post.
  static const scrollDuration = Duration(milliseconds: 250);

  @override
  ConsumerState<DiscussionSheet> createState() => _DiscussionSheetState();
}

class _DiscussionSheetState extends ConsumerState<DiscussionSheet> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// The title block: where the content starts, to scroll back to.
  final _topKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.focusComposer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  DiscussionController get _controller =>
      ref.read(discussionControllerProvider(widget.questionId).notifier);

  /// Posts the text of the field. Once it is posted the field is emptied, unless
  /// it was typed in meanwhile, and the list goes back to its top, where the
  /// new comment is.
  Future<void> _send() async {
    final sent = _text.text;
    final posted = await _controller.post(sent);
    if (!posted || !mounted) return;
    if (_text.text == sent) _text.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _topKey.currentContext;
      if (!mounted || target == null || !target.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: DiscussionSheet.scrollDuration,
          curve: Curves.easeOut,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = discussionControllerProvider(widget.questionId);
    final state = ref.watch(provider);
    final data = state.value;
    final marks = ref.watch(helpfulMarksProvider);
    final now = ref.watch(clockProvider)();
    final controller = ref.read(provider.notifier);
    final status =
        data?.listStatus ??
        (state.hasError
            ? DiscussionListStatus.failed
            : DiscussionListStatus.loading);
    final failedMark = marks.failedIn(widget.questionId);

    return Padding(
      // Rides above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final room = math.min(
            constraints.maxHeight,
            MediaQuery.sizeOf(context).height * DiscussionSheet.heightFactor,
          );
          // What the composer and a notice may take: the sheet's room less the
          // panel's own chrome and the strip kept for the title. Beyond it
          // they scroll, so nothing overflows.
          final footerRoom = math.max(
            0.0,
            room -
                DiscussionSheet.panelChrome -
                MediaQuery.paddingOf(context).bottom -
                DiscussionSheet.contentFloor,
          );
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: room),
            child: AppSheet(
              footer: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: footerRoom),
                child: SingleChildScrollView(
                  // Scrolls from the composer up.
                  reverse: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (data != null && data.postFailed) ...[
                        AppAlert(
                          title: DiscussionSheet.postFailedTitle,
                          tone: AppAlertTone.error,
                          icon: AppIcons.circleX,
                          actionLabel: DiscussionSheet.retryLabel,
                          onAction: () => unawaited(_send()),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ] else if (failedMark != null) ...[
                        AppAlert(
                          title: DiscussionSheet.markFailedTitle,
                          tone: AppAlertTone.error,
                          icon: AppIcons.circleX,
                          actionLabel: DiscussionSheet.retryLabel,
                          onAction: () =>
                              unawaited(controller.markHelpful(failedMark)),
                          onClose: ref
                              .read(helpfulMarksProvider.notifier)
                              .dismissFailure,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      DiscussionComposer(
                        controller: _text,
                        focusNode: _focus,
                        busy: data?.posting ?? false,
                        enabled: data != null,
                        onSend: () => unawaited(_send()),
                      ),
                    ],
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(key: _topKey, total: data?.total),
                  const SizedBox(height: DiscussionSheet.gap),
                  DiscussionFilterChips(
                    selected: data?.filter ?? CommentFilter.all,
                    onSelected: (filter) =>
                        unawaited(controller.selectFilter(filter)),
                  ),
                  const SizedBox(height: DiscussionSheet.gap),
                  DiscussionList(
                    status: status,
                    filter: data?.filter ?? CommentFilter.all,
                    comments: data?.comments ?? const [],
                    now: now,
                    isHelpfulOn: marks.isOn,
                    onHelpful: (comment) =>
                        unawaited(controller.markHelpful(comment)),
                    onReply: _focus.requestFocus,
                    onReport: widget.onReport,
                    onRetry: () => unawaited(controller.retryList()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Class discussion" (S1, Grey-900) over "13 comments" (C3, Grey-500): the
/// 42-tall block of the design ("Frame 1284"), with the heading read as one.
/// While the count is not known its line stays, empty, so nothing moves when it
/// arrives.
class _Header extends StatelessWidget {
  const _Header({super.key, required this.total});

  final int? total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = this.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            DiscussionSheet.title,
            style: AppTypography.s1.copyWith(color: colors.textPrimary),
          ),
        ),
        // A space keeps the line's height while there is no count.
        Text(
          total == null ? ' ' : countNoun(total, 'comment'),
          style: AppTypography.c3.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
