import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../data/models/friends.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/friends_providers.dart';
import 'person_row.dart';

/// The Friends tab's own list (v2 CF8): "Search friends" (filters by
/// name), "Friend requests (2)" (→ the requests page, not drawn), "Studying
/// now" with "Challenge" (opens a quiz battle lobby with the friend
/// invited) or "Cheer", then the friends who are away (not drawn, GAP-68),
/// and "Study with your classmates" with "Invite via Messenger" (copies an
/// invite with the friend code: no Messenger link yet, GAP-68).
///
/// Lo-fi kit → tokens (INC-95): search the DS search field (48, Grey-300
/// at rest; drawn 52 Sage), the requests row a `PlanRow`, section headers
/// S1, rows [PersonRow] with medium outline buttons (40; drawn 53), the
/// invite card a Grey-50 AppCard with S2 and a Large outline button.
class FriendsTab extends ConsumerStatefulWidget {
  const FriendsTab({super.key});

  static const searchPlaceholder = 'Search friends';
  static const studyingTitle = 'Studying now';
  static const othersTitle = 'Your friends';
  static const challengeLabel = 'Challenge';
  static const cheerLabel = 'Cheer';
  static const cheeredLabel = 'Cheered';
  static const inviteTitle = 'Study with your classmates';
  static const inviteLabel = 'Invite via Messenger';
  static const copiedNote = 'Invite copied. Paste it in Messenger or any chat.';
  static const emptyTitle = 'No friends yet';
  static const emptyMessage = 'Add classmates to study and play together.';
  static const addFriendLabel = 'Add friend';
  static const noMatchTitle = 'No friends match';
  static const noMatchMessage = 'Try another name.';
  static const challengeFailed = "Couldn't start the challenge";
  static const cheerFailed = "Couldn't send your cheer";
  static const failedMessage = 'Check your connection and try again.';

  static const _gap = AppSpacing.sm;

  /// "Friend requests (2)".
  static String requestsTitleOf(int count) => 'Friend requests ($count)';

  /// The text "Invite via Messenger" copies.
  static String inviteTextOf(String? code) => code == null
      ? 'Study with me on ClassMeet!'
      : 'Study with me on ClassMeet! Add me with my friend code $code.';

  /// The key of a friend's row.
  static Key rowKeyOf(String friendId) => ValueKey('friend-$friendId');

  @override
  ConsumerState<FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends ConsumerState<FriendsTab> {
  final _search = TextEditingController();
  final _cheered = <String>{};
  String? _busy;
  String? _failure;
  var _copied = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _challenge(Friend friend) async {
    setState(() {
      _busy = friend.id;
      _failure = null;
    });
    try {
      final lobby = await ref
          .read(groupRepositoryProvider)
          .challenge(friendId: friend.id, friendName: friend.name);
      if (!mounted) return;
      setState(() => _busy = null);
      await context.push(Routes.battleLobby(lobby.id));
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _busy = null;
        _failure = FriendsTab.challengeFailed;
      });
    }
  }

  Future<void> _cheer(Friend friend) async {
    setState(() {
      _cheered.add(friend.id);
      _failure = null;
    });
    try {
      await ref.read(friendsRepositoryProvider).cheer(friend.id);
      if (mounted) ref.invalidate(friendsProvider);
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _cheered.remove(friend.id);
        _failure = FriendsTab.cheerFailed;
      });
    }
  }

  Future<void> _invite() async {
    final code = ref.read(friendCodeProvider).value;
    await Clipboard.setData(ClipboardData(text: FriendsTab.inviteTextOf(code)));
    if (mounted) setState(() => _copied = true);
  }

  Widget? _actionOf(Friend friend) {
    if (friend.status.canChallenge) {
      return AppButton(
        label: FriendsTab.challengeLabel,
        size: AppButtonSize.medium,
        style: AppButtonStyle.outline,
        onPressed: _busy == null ? () => _challenge(friend) : null,
      );
    }
    if (!friend.status.isActive) return null;
    final cheered = friend.cheered || _cheered.contains(friend.id);
    return AppButton(
      label: cheered ? FriendsTab.cheeredLabel : FriendsTab.cheerLabel,
      size: AppButtonSize.medium,
      style: AppButtonStyle.outline,
      onPressed: cheered ? null : () => _cheer(friend),
    );
  }

  List<Widget> _friendsBlocks(List<Friend> friends) {
    if (friends.isEmpty) {
      return [
        EmptyState(
          title: FriendsTab.emptyTitle,
          message: FriendsTab.emptyMessage,
          actionLabel: FriendsTab.addFriendLabel,
          onAction: () => context.push(Routes.addFriend),
        ),
      ];
    }
    final matching = friendsMatching(friends, _search.text);
    if (matching.isEmpty) {
      return const [
        EmptyState(
          title: FriendsTab.noMatchTitle,
          message: FriendsTab.noMatchMessage,
        ),
      ];
    }
    Widget row(Friend f) => PersonRow(
      key: FriendsTab.rowKeyOf(f.id),
      name: f.name,
      line: friendLineOf(f),
      trailing: _actionOf(f),
      personKey: PersonRow.tapKeyOf(f.id),
      onTap: () => context.push(Routes.person(f.id)),
    );
    final active = matching.where((f) => f.status.isActive).toList();
    final away = matching.where((f) => !f.status.isActive).toList();
    return [
      if (active.isNotEmpty) ...[
        const SectionHeader(title: FriendsTab.studyingTitle),
        for (final f in active) row(f),
      ],
      if (away.isNotEmpty) ...[
        const SectionHeader(title: FriendsTab.othersTitle),
        for (final f in away) row(f),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final friendsView = ref.watch(friendsProvider);
    final requests = ref.watch(friendRequestsProvider).value ?? const [];
    // Loaded here, so the invite has the code at hand.
    ref.watch(friendCodeProvider);
    final friends = friendsView.value;

    final List<Widget> friendBlocks;
    if (friends != null) {
      friendBlocks = _friendsBlocks(friends);
    } else if (friendsView.hasError && !friendsView.isLoading) {
      friendBlocks = [
        ErrorState(
          onRetry: () => ref
            ..invalidate(friendsProvider)
            ..invalidate(friendRequestsProvider),
        ),
      ];
    } else {
      friendBlocks = const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }

    final blocks = <Widget>[
      AppTextField.search(
        controller: _search,
        placeholder: FriendsTab.searchPlaceholder,
        onChanged: (_) => setState(() {}),
      ),
      if (requests.isNotEmpty)
        PlanRow(
          icon: AppIcons.userPlus,
          title: FriendsTab.requestsTitleOf(requests.length),
          subtitle: requests.map((r) => r.name).join(', '),
          onTap: () => context.push(Routes.friendRequests),
        ),
      if (_failure case final failure?)
        AppAlert(
          title: failure,
          message: FriendsTab.failedMessage,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _failure = null),
        ),
      ...friendBlocks,
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              FriendsTab.inviteTitle,
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: FriendsTab.inviteLabel,
              style: AppButtonStyle.outline,
              expand: true,
              onPressed: _invite,
            ),
            if (_copied) ...[
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                liveRegion: true,
                child: Text(
                  FriendsTab.copiedNote,
                  textAlign: TextAlign.center,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: FriendsTab._gap),
          block,
        ],
      ],
    );
  }
}
