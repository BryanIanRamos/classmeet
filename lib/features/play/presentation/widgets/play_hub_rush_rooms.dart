import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_avatar.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../data/models/rush_room.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/rush_room_controller.dart';
import 'play_hub_section_header.dart';
import 'rush_join_sheet.dart';

/// "Rooms with friends" on the Play hub (D-36, D-37, no Figma frame): the
/// header's "Join with a code" opens [RushJoinSheet], and each invite to a
/// room reads "Ara Dela Cruz invited you", the quiz and the game (Semester
/// Rush: its length), with Decline and Join. Joining opens the room. The
/// invites are an extra, as the hub's other extras: left out while they
/// load or when they fail.
class PlayHubRushRooms extends ConsumerStatefulWidget {
  const PlayHubRushRooms({super.key, required this.onOpen});

  /// Opens a route (the hub reloads when the user comes back).
  final ValueChanged<String> onOpen;

  static const title = 'Rooms with friends';
  static const joinWithCodeLabel = 'Join with a code';
  static const joinLabel = 'Join';
  static const declineLabel = 'Decline';
  static const joinFailedTitle = "Couldn't join the room";
  static const joinFailedBody = 'It may have started or closed.';

  /// "Ara Dela Cruz invited you".
  static String invitedByOf(RushInvite invite) =>
      '${invite.fromName} invited you';

  /// "Intro to Computing Quiz · Full · 12 rounds" (Semester Rush), or
  /// "Intro to Computing Quiz · Quiz Battle".
  static String lineOf(RushInvite invite) => invite.game.hasLength
      ? '${invite.quizTitle} · ${invite.length.label} · '
            '${invite.length.rounds} rounds'
      : '${invite.quizTitle} · ${invite.game.label}';

  static Key inviteKeyOf(String code) => ValueKey('rush-hub-invite-$code');
  static Key joinKeyOf(String code) => ValueKey('rush-hub-join-$code');
  static Key declineKeyOf(String code) => ValueKey('rush-hub-decline-$code');

  @override
  ConsumerState<PlayHubRushRooms> createState() => _PlayHubRushRoomsState();
}

class _PlayHubRushRoomsState extends ConsumerState<PlayHubRushRooms> {
  var _joining = false;
  var _failed = false;

  Future<void> _joinWithCode() async {
    final code = await showRushJoinSheet(context);
    if (code != null && mounted) widget.onOpen(Routes.rushRoom(code));
  }

  Future<void> _join(RushInvite invite) async {
    if (_joining) return;
    setState(() {
      _joining = true;
      _failed = false;
    });
    try {
      await ref.read(rushRoomRepositoryProvider).joinRoom(invite.code);
      if (!mounted) return;
      setState(() => _joining = false);
      ref.invalidate(rushInvitesProvider);
      widget.onOpen(Routes.rushRoom(invite.code));
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _joining = false;
        _failed = true;
      });
      ref.invalidate(rushInvitesProvider);
    }
  }

  Future<void> _decline(RushInvite invite) async {
    try {
      await ref.read(rushRoomRepositoryProvider).declineInvite(invite.code);
    } on RepositoryException {
      // It stays listed; the next load shows it again.
    }
    if (mounted) ref.invalidate(rushInvitesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final invites = ref.watch(rushInvitesProvider).value ?? const [];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayHubSectionHeader(
          title: PlayHubRushRooms.title,
          trailing: PlayHubRushRooms.joinWithCodeLabel,
          onTrailingTap: () => unawaited(_joinWithCode()),
        ),
        if (_failed) ...[
          const SizedBox(height: AppSpacing.sm),
          const AppAlert(
            title: PlayHubRushRooms.joinFailedTitle,
            message: PlayHubRushRooms.joinFailedBody,
            tone: AppAlertTone.error,
            icon: AppIcons.circleX,
          ),
        ],
        for (final invite in invites) ...[
          const SizedBox(height: AppSpacing.sm),
          _InviteCard(
            invite: invite,
            busy: _joining,
            onJoin: () => unawaited(_join(invite)),
            onDecline: () => unawaited(_decline(invite)),
          ),
        ],
      ],
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.busy,
    required this.onJoin,
    required this.onDecline,
  });

  final RushInvite invite;
  final bool busy;
  final VoidCallback onJoin;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      key: PlayHubRushRooms.inviteKeyOf(invite.code),
      color: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar.letter(letter: invite.fromName),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      PlayHubRushRooms.invitedByOf(invite),
                      style: AppTypography.b2.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      PlayHubRushRooms.lineOf(invite),
                      style: AppTypography.b3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  key: PlayHubRushRooms.declineKeyOf(invite.code),
                  label: PlayHubRushRooms.declineLabel,
                  size: AppButtonSize.small,
                  style: AppButtonStyle.outline,
                  tone: AppButtonTone.neutral,
                  expand: true,
                  onPressed: busy ? null : onDecline,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  key: PlayHubRushRooms.joinKeyOf(invite.code),
                  label: PlayHubRushRooms.joinLabel,
                  size: AppButtonSize.small,
                  expand: true,
                  onPressed: busy ? null : onJoin,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
