import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/friends.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/friends_providers.dart';
import '../widgets/person_row.dart';

/// Friend requests (`/friends/requests`, not drawn: GAP-68), from CF8's
/// "Friend requests (2)": each request as a [PersonRow] with "Accept"
/// (small filled) and "Decline" (small outline). An answered request
/// leaves the list; a failed answer keeps it under an error alert.
class FriendRequestsScreen extends ConsumerStatefulWidget {
  const FriendRequestsScreen({super.key});

  static const title = 'Friend requests';
  static const acceptLabel = 'Accept';
  static const declineLabel = 'Decline';
  static const emptyTitle = 'No requests';
  static const emptyMessage =
      'When someone asks to be friends, it shows up here.';
  static const failedTitle = "Couldn't answer the request";
  static const failedMessage = 'Check your connection and try again.';

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );

  /// The key of a request's row.
  static Key rowKeyOf(String requestId) => ValueKey('request-$requestId');

  @override
  ConsumerState<FriendRequestsScreen> createState() =>
      _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends ConsumerState<FriendRequestsScreen> {
  final _answered = <String>{};
  String? _busy;
  var _failed = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.friends);
    }
  }

  Future<void> _answer(FriendRequest request, {required bool accept}) async {
    setState(() {
      _busy = request.id;
      _failed = false;
    });
    try {
      await ref
          .read(friendsRepositoryProvider)
          .answerRequest(request.id, accept: accept);
      if (!mounted) return;
      setState(() {
        _busy = null;
        _answered.add(request.id);
      });
      ref
        ..invalidate(friendRequestsProvider)
        ..invalidate(friendsProvider);
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _busy = null;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(friendRequestsProvider);
    final requests = view.value?.where((r) => !_answered.contains(r.id));

    final Widget body;
    if (requests != null) {
      body = ListView(
        padding: FriendRequestsScreen._padding,
        children: [
          if (_failed) ...[
            AppAlert(
              title: FriendRequestsScreen.failedTitle,
              message: FriendRequestsScreen.failedMessage,
              tone: AppAlertTone.error,
              onClose: () => setState(() => _failed = false),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (requests.isEmpty)
            const EmptyState(
              title: FriendRequestsScreen.emptyTitle,
              message: FriendRequestsScreen.emptyMessage,
            ),
          for (final (i, request) in requests.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            PersonRow(
              key: FriendRequestsScreen.rowKeyOf(request.id),
              name: request.name,
              line: request.caption,
              personKey: PersonRow.tapKeyOf(request.id),
              onTap: () => context.push(Routes.person(request.id)),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: FriendRequestsScreen.acceptLabel,
                    size: AppButtonSize.small,
                    expand: true,
                    onPressed: _busy == null
                        ? () => _answer(request, accept: true)
                        : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: AppButton(
                    label: FriendRequestsScreen.declineLabel,
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    expand: true,
                    onPressed: _busy == null
                        ? () => _answer(request, accept: false)
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: FriendRequestsScreen._padding,
          child: ErrorState(
            onRetry: () => ref.invalidate(friendRequestsProvider),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: FriendRequestsScreen.title, onBack: _back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
