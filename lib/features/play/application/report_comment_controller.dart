import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/comment.dart';
import '../../../data/providers.dart';

/// "Report a comment" (GAP-19): the comment, the reason chosen, and where
/// sending stands.
final class ReportCommentState {
  const ReportCommentState({
    required this.comment,
    this.reason,
    this.details = '',
    this.sending = false,
    this.sent = false,
    this.failed = false,
  });

  final Comment comment;
  final ReportReason? reason;
  final String details;
  final bool sending;
  final bool sent;
  final bool failed;

  bool get canSend => reason != null && !sending && !sent;

  ReportCommentState copyWith({
    ReportReason? reason,
    String? details,
    bool? sending,
    bool? sent,
    bool? failed,
  }) => ReportCommentState(
    comment: comment,
    reason: reason ?? this.reason,
    details: details ?? this.details,
    sending: sending ?? this.sending,
    sent: sent ?? this.sent,
    failed: failed ?? this.failed,
  );
}

class ReportCommentController extends AsyncNotifier<ReportCommentState> {
  ReportCommentController(this.commentId);

  final String commentId;

  @override
  Future<ReportCommentState> build() async => ReportCommentState(
    comment: await ref.watch(commentRepositoryProvider).fetchComment(commentId),
  );

  void _edit(ReportCommentState Function(ReportCommentState) change) {
    final current = state.value;
    if (current == null || current.sent) return;
    state = AsyncData(change(current));
  }

  void setReason(ReportReason reason) =>
      _edit((s) => s.copyWith(reason: reason, failed: false));

  void setDetails(String details) => _edit((s) => s.copyWith(details: details));

  /// Sends the report once; a failure says so and the button tries again.
  Future<void> send() async {
    final current = state.value;
    final reason = current?.reason;
    if (current == null || reason == null || !current.canSend) return;
    state = AsyncData(current.copyWith(sending: true, failed: false));
    try {
      await ref
          .read(commentRepositoryProvider)
          .reportComment(commentId, reason: reason, details: current.details);
      if (ref.mounted) {
        state = AsyncData(current.copyWith(sending: false, sent: true));
      }
    } on Object {
      if (ref.mounted) {
        state = AsyncData(current.copyWith(sending: false, failed: true));
      }
    }
  }
}

final reportCommentProvider = AsyncNotifierProvider.autoDispose
    .family<ReportCommentController, ReportCommentState, String>(
      ReportCommentController.new,
    );
