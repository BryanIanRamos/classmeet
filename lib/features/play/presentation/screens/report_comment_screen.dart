import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../core/widgets/selection/selectable_card.dart';
import '../../../../data/models/comment.dart';
import '../../../create/presentation/widgets/manual_quiz_field_row.dart';
import '../../application/report_comment_controller.dart';

/// "Report a comment" (GAP-19, `/play/report/:commentId`, no frame): from
/// a comment's "Report" in a question's discussion and on Quiz insights.
///
/// A status page: a Talon card quoting the comment and its author, then
/// "Why are you reporting it?" with a radio card per [ReportReason], an
/// optional "Anything else?" field and "Send report", which waits for a
/// reason. Sent, the card turns Sprout ("Thanks for telling us") and the
/// button reads "Done"; a failed send shows an alert and the button tries
/// again. Loading shows a loader; a comment that can't be loaded an
/// [ErrorState] with a retry. Back pops, or goes to Play on a deep link.
class ReportCommentScreen extends ConsumerStatefulWidget {
  const ReportCommentScreen({super.key, required this.commentId});

  final String commentId;

  static const title = 'Report a comment';
  static const eyebrow = 'CLASS DISCUSSION';
  static const reasonTitle = 'Why are you reporting it?';
  static const detailsLabel = 'Anything else? (optional)';
  static const detailsHint = 'What should we know?';
  static const sendLabel = 'Send report';
  static const doneLabel = 'Done';
  static const sentTitle = 'Thanks for telling us';
  static const sentBody =
      "We'll look at it. Comments that break the class rules are taken "
      'down, and nobody is told who reported them.';
  static const failedTitle = "Your report didn't send. Try again.";

  /// "“Just memorize the acronym.” · Joshua Rosales".
  static String quoteOf(Comment c) => '“${c.body}” · ${c.authorName}';

  static Key reasonKeyOf(ReportReason r) => ValueKey('report-reason-${r.name}');
  static const detailsKey = Key('report-details');

  @override
  ConsumerState<ReportCommentScreen> createState() => _ReportCommentState();
}

class _ReportCommentState extends ConsumerState<ReportCommentScreen> {
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = reportCommentProvider(widget.commentId);
    final view = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final state = view.value;
    if (state == null) {
      return StatusScaffold(
        title: ReportCommentScreen.title,
        onBack: _back,
        card: const AppStatusCard(
          eyebrow: ReportCommentScreen.eyebrow,
          title: ReportCommentScreen.title,
          icon: AppIcons.messageCircle,
          tone: AppStatusTone.talon,
        ),
        children: [
          if (view.hasError && !view.isLoading)
            ErrorState(onRetry: () => ref.invalidate(provider))
          else
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: AppLoader()),
            ),
        ],
      );
    }
    if (state.sent) {
      return StatusScaffold(
        title: ReportCommentScreen.title,
        onBack: _back,
        card: const AppStatusCard(
          eyebrow: ReportCommentScreen.eyebrow,
          title: ReportCommentScreen.sentTitle,
          body: ReportCommentScreen.sentBody,
          icon: AppIcons.circleCheck,
          tone: AppStatusTone.sprout,
        ),
        primaryLabel: ReportCommentScreen.doneLabel,
        onPrimary: _back,
      );
    }
    final colors = context.colors;
    return StatusScaffold(
      title: ReportCommentScreen.title,
      onBack: _back,
      card: AppStatusCard(
        eyebrow: ReportCommentScreen.eyebrow,
        title: ReportCommentScreen.title,
        body: ReportCommentScreen.quoteOf(state.comment),
        icon: AppIcons.messageCircle,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: ReportCommentScreen.sendLabel,
      onPrimary: state.canSend ? () => unawaited(controller.send()) : null,
      children: [
        Text(
          ReportCommentScreen.reasonTitle,
          style: AppTypography.s1.copyWith(color: colors.textPrimary),
        ),
        for (final reason in ReportReason.values)
          SelectableCard(
            key: ReportCommentScreen.reasonKeyOf(reason),
            title: reason.label,
            description: reason.description,
            selected: state.reason == reason,
            indicator: SelectableCardIndicator.radio,
            onTap: () => controller.setReason(reason),
          ),
        ManualQuizFieldRow(
          key: ReportCommentScreen.detailsKey,
          label: ReportCommentScreen.detailsLabel,
          hint: ReportCommentScreen.detailsHint,
          controller: _details,
          onChanged: controller.setDetails,
          multiline: true,
          minLines: 3,
        ),
        if (state.failed)
          const AppAlert(
            title: ReportCommentScreen.failedTitle,
            tone: AppAlertTone.error,
          ),
      ],
    );
  }
}
