import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/groups.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/group_providers.dart';

/// A thread in a group's room (`/friends/group/:groupId/thread/:threadId`,
/// not drawn: GAP-70), from a CF12 thread row or "New thread".
///
/// The bar shows the thread's title over the group's name; the messages
/// follow oldest first (the first one opened the thread), the student's on
/// the right in Sage-50, the others on the left in Grey-50, each with its
/// author and how long ago. The reply field sits at the foot; a sent reply
/// clears it, a failed one keeps the text under an error alert.
class GroupThreadScreen extends ConsumerStatefulWidget {
  const GroupThreadScreen({
    super.key,
    required this.groupId,
    required this.threadId,
  });

  final String groupId;
  final String threadId;

  static const fallbackTitle = 'Thread';
  static const replyPlaceholder = 'Write a reply';
  static const sendLabel = 'Send reply';
  static const sendFailed = "Couldn't send your reply";
  static const sendFailedMessage = 'Check your connection and try again.';

  /// Key of the send button.
  static const sendKey = ValueKey('thread-send');

  /// The key of a message.
  static Key messageKeyOf(String messageId) => ValueKey('message-$messageId');

  @override
  ConsumerState<GroupThreadScreen> createState() => _GroupThreadScreenState();
}

class _GroupThreadScreenState extends ConsumerState<GroupThreadScreen> {
  final _reply = TextEditingController();
  var _sending = false;
  var _failed = false;

  ({String groupId, String threadId}) get _ids =>
      (groupId: widget.groupId, threadId: widget.threadId);

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.groupRoom(widget.groupId));
    }
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _failed = false;
    });
    try {
      await ref
          .read(groupRepositoryProvider)
          .postMessage(widget.groupId, widget.threadId, text);
      if (!mounted) return;
      _reply.clear();
      ref
        ..invalidate(threadMessagesProvider(_ids))
        ..invalidate(groupRoomProvider(widget.groupId));
      setState(() => _sending = false);
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(threadMessagesProvider(_ids));
    final room = ref.watch(groupRoomProvider(widget.groupId)).value;
    final thread = room?.threads
        .where((t) => t.id == widget.threadId)
        .firstOrNull;
    final messages = view.value;
    final title =
        thread?.title ??
        messages?.firstOrNull?.text ??
        GroupThreadScreen.fallbackTitle;

    final Widget body;
    if (messages != null) {
      final now = ref.watch(clockProvider)();
      body = ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final (i, m) in messages.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _MessageBubble(
              key: GroupThreadScreen.messageKeyOf(m.id),
              message: m,
              now: now,
            ),
          ],
        ],
      );
    } else if (view.hasError && !view.isLoading) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ErrorState(
          onRetry: () => ref.invalidate(threadMessagesProvider(_ids)),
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
            AppNavbarTop(
              title: title,
              subtitle: room?.group.name,
              onBack: _back,
              showBottomBorder: true,
            ),
            Expanded(child: body),
            if (_failed)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: AppAlert(
                  title: GroupThreadScreen.sendFailed,
                  message: GroupThreadScreen.sendFailedMessage,
                  tone: AppAlertTone.error,
                  onClose: () => setState(() => _failed = false),
                ),
              ),
            if (messages != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _reply,
                        placeholder: GroupThreadScreen.replyPlaceholder,
                        size: AppTextFieldSize.medium,
                        textInputAction: TextInputAction.send,
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ListenableBuilder(
                      listenable: _reply,
                      builder: (context, _) => AppButton.icon(
                        key: GroupThreadScreen.sendKey,
                        icon: AppIcons.sendHorizontal,
                        semanticLabel: GroupThreadScreen.sendLabel,
                        size: AppButtonSize.medium,
                        onPressed: _reply.text.trim().isEmpty || _sending
                            ? null
                            : _send,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A message: the author and how long ago over the text in a bubble, on
/// the right in Sage-50 for the student, else on the left in Grey-50.
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({super.key, required this.message, required this.now});

  final GroupMessage message;
  final DateTime now;

  /// The widest a bubble grows, as a share of the row.
  static const _maxShare = 0.8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mine = message.isYou;
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth * _maxShare,
          ),
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                '${message.author} · ${shortAgoOf(message.sentAt, now)}',
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: mine ? AppColors.sage50 : AppColors.grey50,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    message.text,
                    style: AppTypography.b3.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
