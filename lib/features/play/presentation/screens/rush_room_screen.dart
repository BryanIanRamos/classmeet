import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_avatar.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/rush_room.dart';
import '../../../friends/application/friends_providers.dart';
import '../../application/rush_room_controller.dart';

/// A room for a game with friends (D-36, D-37; no Figma frame; built from
/// the CF13 battle lobby's parts): the quiz and the game (Semester Rush:
/// its length), the room code with "Copy invite", the seats two to a row
/// (host, ready, not ready, invited, can't join, computer · level), and for
/// the host: invite friends, add a computer classmate and the length
/// (Semester Rush only), remove a seat, and "Start match (n of m ready)";
/// for a guest: Ready and whom they wait for.
///
/// Once the room starts, the page hands over to the match. Back asks
/// first: the host leaving closes the room. A closed room says so; a room
/// the student is not in offers to join it.
class RushRoomScreen extends ConsumerStatefulWidget {
  const RushRoomScreen({super.key, required this.code});

  final String code;

  static const title = 'Semester Rush room';
  static const codeLabel = 'Room code';
  static const copyLabel = 'Copy invite';
  static const copiedNote = 'Invite copied. Paste it in any chat.';
  static const lengthLabel = 'Length';
  static const inviteLabel = 'Invite friends';
  static const addComputerLabel = 'Add computer';
  static const readyLabel = "I'm ready";
  static const notReadyLabel = 'Not ready';
  static const needMoreNote =
      'Invite a friend or add a computer classmate to start.';
  static const needFriendNote = 'Invite a friend to start.';

  /// "Quiz Battle room".
  static String titleOf(RoomGame game) => '${game.label} room';

  /// The line under the quiz: Semester Rush's length ("Quick · 8
  /// rounds"), or the game and its players ("Quiz Battle · 1 on 1").
  static String detailOf(RushRoom room) => switch (room.game) {
    RoomGame.semesterRush => lengthOf(room.length),
    RoomGame.streakRace ||
    RoomGame.quizBattle ||
    RoomGame.summitClimb => '${room.game.label} · ${_sizeOf(room.game)}',
  };

  /// "up to 6 players", "1 on 1", "a rope of 3".
  static String _sizeOf(RoomGame game) => switch (game) {
    RoomGame.summitClimb => 'a rope of ${game.maxSeats}',
    _ when game.maxSeats == 2 => '1 on 1',
    _ => 'up to ${game.maxSeats} players',
  };
  static const notReadyNote = 'The match starts once everyone in is ready.';
  static const fullNote = 'The room is full.';
  static const leaveTitle = 'Leave the room?';
  static const leaveHostBody = 'The room closes for everyone in it.';
  static const leaveGuestBody = 'You can join again with the code.';
  static const leaveLabel = 'Leave';
  static const stayLabel = 'Stay';
  static const closedTitle = 'This room closed';
  static const closedBody =
      'The host left. Create a room from a quiz, or join another with its '
      'code.';
  static const overTitle = 'This match is over';
  static const overBody = 'Create a room from a quiz to play again.';
  static const notInTitle = "You're not in this room";
  static const notInBody = 'Join to take a seat.';
  static const joinLabel = 'Join room';
  static const backToPlayLabel = 'Back to Play';
  static const removeLabel = 'Remove';

  /// "Quick · 8 rounds".
  static String lengthOf(RushLength length) =>
      '${length.label} · ${length.rounds} rounds';

  /// "Players (3 of 6)".
  static String playersTitleOf(RushRoom room) =>
      'Players (${room.taken.length} of ${room.game.maxSeats})';

  /// "Start match (2 of 3 ready)".
  static String startLabelOf(RushRoom room) =>
      'Start match (${room.readyCount} of ${room.players.length} ready)';

  /// "Waiting for Joshua to start."
  static String waitingForHostOf(RushRoom room) =>
      'Waiting for ${room.host.name.split(' ').first} to start.';

  /// What "Copy invite" copies.
  static String inviteTextOf(RushRoom room) {
    final detail = room.game.hasLength
        ? lengthOf(room.length).toLowerCase()
        : _sizeOf(room.game);
    return 'Play ${room.game.label} with me on ClassMeet: '
        '${room.quizTitle}, $detail. Join with the code ${room.code} '
        '(classmeet.app/rush/${room.code}).';
  }

  /// The line under a seat's name.
  static String stateOf(RushRoom room, RushSeat seat) {
    if (seat.id == room.hostId) return 'Host';
    if (seat.isComputer) return 'Computer · ${seat.level!.label}';
    return switch (seat.state) {
      RushSeatState.ready => 'Ready',
      RushSeatState.joined => 'Not ready',
      RushSeatState.invited => 'Invited…',
      RushSeatState.declined => "Can't join",
      RushSeatState.playing => 'Playing',
      RushSeatState.away => 'Away',
      RushSeatState.left => 'Left',
    };
  }

  /// "Couldn't invite them. Try again." and the like.
  static String failureOf(RushRoomAction action) => switch (action) {
    RushRoomAction.invite => "Couldn't send the invite",
    RushRoomAction.addComputer => "Couldn't add a computer classmate",
    RushRoomAction.remove => "Couldn't remove the seat",
    RushRoomAction.length => "Couldn't change the length",
    RushRoomAction.ready => "Couldn't change Ready",
    RushRoomAction.start => "Couldn't start the match",
    RushRoomAction.leave => "Couldn't leave the room",
    RushRoomAction.join => "Couldn't join the room",
  };
  static const failureBody = 'Please check your connection and try again.';

  /// Where the room's match plays once it starts; null for a game whose
  /// match is not built yet.
  static String? matchRouteOf(RushRoom room) => switch (room.game) {
    RoomGame.semesterRush => Routes.semesterRush(room.quizId, {
      'room': room.code,
    }),
    RoomGame.streakRace => Routes.streakRace(room.code),
    RoomGame.quizBattle => Routes.quizBattleRoom(room.code),
    RoomGame.summitClimb => Routes.summitClimbRoom(room.code),
  };

  static Key seatKeyOf(String id) => ValueKey('rush-seat-$id');
  static Key removeKeyOf(String id) => ValueKey('rush-seat-remove-$id');
  static Key lengthKeyOf(RushLength length) =>
      ValueKey('rush-room-length-${length.name}');
  static const startKey = ValueKey('rush-room-start');
  static const readyKey = ValueKey('rush-room-ready');
  static const inviteKey = ValueKey('rush-room-invite');
  static const addComputerKey = ValueKey('rush-room-add-computer');
  static const copyKey = ValueKey('rush-room-copy');
  static const leaveKey = ValueKey('rush-room-leave');

  /// Size of a seat's avatar.
  static const avatarSize = AppAvatarSize.large;

  @override
  ConsumerState<RushRoomScreen> createState() => _RushRoomScreenState();
}

class _RushRoomScreenState extends ConsumerState<RushRoomScreen> {
  var _copied = false;
  var _handedOver = false;

  RushRoomController get _controller =>
      ref.read(rushRoomControllerProvider(widget.code).notifier);

  void _toPlay() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  /// Back: asks first while the student has a seat in the open room.
  Future<void> _back() async {
    final room = ref.read(rushRoomProvider(widget.code)).value;
    final seated =
        room != null &&
        room.status == RushRoomStatus.open &&
        (room.me?.state.isIn ?? false);
    if (!seated) return _toPlay();
    final leave = await showAppSheet<bool>(
      context,
      builder: (_) => _LeaveSheet(host: room.iAmHost),
    );
    if (leave != true || !mounted) return;
    if (await _controller.leave() && mounted) _toPlay();
  }

  Future<void> _copy(RushRoom room) async {
    await Clipboard.setData(
      ClipboardData(text: RushRoomScreen.inviteTextOf(room)),
    );
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final provider = rushRoomProvider(widget.code);
    // The match begins: everyone in the room goes to the board.
    ref.listen(provider, (_, next) {
      final room = next.value;
      if (_handedOver || room == null) return;
      if (room.status != RushRoomStatus.playing) return;
      if (room.me?.state != RushSeatState.playing) return;
      final route = RushRoomScreen.matchRouteOf(room);
      if (route == null) return;
      _handedOver = true;
      context.pushReplacement(route);
    });
    final view = ref.watch(provider);
    final actions = ref.watch(rushRoomControllerProvider(widget.code));
    final room = view.value;

    final Widget body;
    Widget? bottom;
    if (room != null) {
      final me = room.me;
      if (room.status == RushRoomStatus.closed) {
        body = _Message(
          title: RushRoomScreen.closedTitle,
          message: RushRoomScreen.closedBody,
          actionLabel: RushRoomScreen.backToPlayLabel,
          onAction: _toPlay,
        );
      } else if (room.status != RushRoomStatus.open &&
          !(me?.state.isIn ?? false)) {
        body = _Message(
          title: RushRoomScreen.overTitle,
          message: RushRoomScreen.overBody,
          actionLabel: RushRoomScreen.backToPlayLabel,
          onAction: _toPlay,
        );
      } else if (me == null || !me.state.isIn) {
        body = _Message(
          title: RushRoomScreen.notInTitle,
          message: RushRoomScreen.notInBody,
          actionLabel: RushRoomScreen.joinLabel,
          onAction: actions.busy == RushRoomAction.join
              ? null
              : () => unawaited(_controller.join()),
        );
      } else {
        body = _Room(
          room: room,
          copied: _copied,
          onCopy: () => _copy(room),
          controller: _controller,
        );
        bottom = _Actions(
          room: room,
          actions: actions,
          controller: _controller,
        );
      }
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Scaffold(
        backgroundColor: colors.surfaceWhite,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppNavbarTop(
                title: room == null
                    ? RushRoomScreen.title
                    : RushRoomScreen.titleOf(room.game),
                onBack: () => unawaited(_back()),
              ),
              Expanded(child: body),
              ?bottom,
            ],
          ),
        ),
      ),
    );
  }
}

/// A whole-page message with one action.
class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: EmptyState(
        title: title,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    ),
  );
}

/// The quiz, the code, the seats and (for the host) the room's settings.
class _Room extends StatelessWidget {
  const _Room({
    required this.room,
    required this.copied,
    required this.onCopy,
    required this.controller,
  });

  final RushRoom room;
  final bool copied;
  final VoidCallback onCopy;
  final RushRoomController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Who said no stays in view ("Can't join") until the host clears it.
    final seats = [
      for (final seat in room.seats)
        if (seat.state != RushSeatState.left) seat,
    ];
    final host = room.iAmHost;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        Text(
          room.quizTitle,
          style: AppTypography.s2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          RushRoomScreen.detailOf(room),
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        _CodeCard(room: room, onCopy: onCopy),
        if (copied) ...[
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              RushRoomScreen.copiedNote,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(title: RushRoomScreen.playersTitleOf(room)),
        for (var i = 0; i < seats.length; i += 2) ...[
          const SizedBox(height: AppSpacing.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SeatCard(
                    room: room,
                    seat: seats[i],
                    onRemove: host ? controller.remove : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: i + 1 < seats.length
                      ? _SeatCard(
                          room: room,
                          seat: seats[i + 1],
                          onRemove: host ? controller.remove : null,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
        if (host) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  key: RushRoomScreen.inviteKey,
                  label: RushRoomScreen.inviteLabel,
                  size: AppButtonSize.medium,
                  style: AppButtonStyle.outline,
                  leadingIcon: AppIcons.userPlus,
                  expand: true,
                  onPressed: () => showAppSheet<void>(
                    context,
                    builder: (_) => _InviteSheet(code: room.code),
                  ),
                ),
              ),
              if (room.game.allowsComputers) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    key: RushRoomScreen.addComputerKey,
                    label: RushRoomScreen.addComputerLabel,
                    size: AppButtonSize.medium,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.bot,
                    expand: true,
                    onPressed: room.isFull
                        ? null
                        : () => showAppSheet<void>(
                            context,
                            builder: (_) =>
                                _ComputerSheet(controller: controller),
                          ),
                  ),
                ),
              ],
            ],
          ),
          if (room.isFull) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              RushRoomScreen.fullNote,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          ],
          if (room.game.hasLength) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              RushRoomScreen.lengthLabel,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final length in RushLength.values)
                  AppChip.choice(
                    key: RushRoomScreen.lengthKeyOf(length),
                    label: RushRoomScreen.lengthOf(length),
                    selected: room.length == length,
                    onSelected: (_) => controller.setLength(length),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

/// The room code, big, with "Copy invite".
class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.room, required this.onCopy});

  final RushRoom room;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label:
                  '${RushRoomScreen.codeLabel}: '
                  '${room.code.split('').join(' ')}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    RushRoomScreen.codeLabel,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    room.code,
                    style: AppTypography.h3.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: AppSpacing.xxs,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AppButton(
            key: RushRoomScreen.copyKey,
            label: RushRoomScreen.copyLabel,
            size: AppButtonSize.small,
            leadingIcon: AppIcons.copy,
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

/// A seat: the avatar, the name ("You" for the student) and its state; the
/// host can take back any seat but their own.
class _SeatCard extends StatelessWidget {
  const _SeatCard({required this.room, required this.seat, this.onRemove});

  final RushRoom room;
  final RushSeat seat;
  final Future<bool> Function(String seatId)? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = seat.isMe ? 'You' : seat.name;
    final state = RushRoomScreen.stateOf(room, seat);
    final dim =
        seat.state == RushSeatState.invited ||
        seat.state == RushSeatState.declined;
    final removable = onRemove != null && seat.id != room.hostId;
    return AppCard(
      key: RushRoomScreen.seatKeyOf(seat.id),
      color: AppColors.white,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Semantics(
            label: '$name, $state',
            excludeSemantics: true,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  if (seat.isComputer)
                    const AppAvatar.icon(
                      icon: AppIcons.bot,
                      size: RushRoomScreen.avatarSize,
                      backgroundColor: AppColors.sky500,
                    )
                  else
                    AppAvatar.letter(
                      letter: seat.name,
                      size: RushRoomScreen.avatarSize,
                      backgroundColor: dim
                          ? AppColors.grey300
                          : AppColors.sage500,
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.s2.copyWith(
                      color: dim ? colors.textSecondary : colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    state,
                    textAlign: TextAlign.center,
                    style: AppTypography.b3.copyWith(
                      color: seat.state == RushSeatState.ready
                          ? colors.textSuccess
                          : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (removable)
            Positioned(
              top: -AppSpacing.sm,
              right: -AppSpacing.sm,
              child: IconButton(
                key: RushRoomScreen.removeKeyOf(seat.id),
                tooltip: '${RushRoomScreen.removeLabel} $name',
                onPressed: () => onRemove!(seat.id),
                icon: Icon(AppIcons.x, color: colors.iconGrey),
              ),
            ),
        ],
      ),
    );
  }
}

/// The pinned actions: the host's Start, or a guest's Ready; the last
/// failure above them.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.room,
    required this.actions,
    required this.controller,
  });

  final RushRoom room;
  final RushRoomActions actions;
  final RushRoomController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failed = actions.failed;
    final String note;
    final Widget button;
    if (room.iAmHost) {
      note = room.players.length < room.game.minSeats
          ? (room.game.allowsComputers
                ? RushRoomScreen.needMoreNote
                : RushRoomScreen.needFriendNote)
          : RushRoomScreen.notReadyNote;
      button = AppButton(
        key: RushRoomScreen.startKey,
        label: RushRoomScreen.startLabelOf(room),
        expand: true,
        onPressed: room.canStart && actions.busy != RushRoomAction.start
            ? controller.start
            : null,
      );
    } else {
      final ready = room.me?.state == RushSeatState.ready;
      note = RushRoomScreen.waitingForHostOf(room);
      button = AppButton(
        key: RushRoomScreen.readyKey,
        label: ready ? RushRoomScreen.notReadyLabel : RushRoomScreen.readyLabel,
        style: ready ? AppButtonStyle.outline : AppButtonStyle.filled,
        expand: true,
        onPressed: actions.busy == RushRoomAction.ready
            ? null
            : () => controller.setReady(ready: !ready),
      );
    }
    final showNote = !room.iAmHost || !room.canStart;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failed != null) ...[
            AppAlert(
              title: RushRoomScreen.failureOf(failed),
              message: RushRoomScreen.failureBody,
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (showNote) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                note,
                textAlign: TextAlign.center,
                style: AppTypography.c1.copyWith(color: colors.textSecondary),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          button,
        ],
      ),
    );
  }
}

/// "Leave the room?" with Leave and Stay.
class _LeaveSheet extends StatelessWidget {
  const _LeaveSheet({required this.host});

  final bool host;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppSheet(
      title: RushRoomScreen.leaveTitle,
      footer: Row(
        children: [
          Expanded(
            child: AppButton(
              label: RushRoomScreen.stayLabel,
              style: AppButtonStyle.outline,
              tone: AppButtonTone.neutral,
              expand: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppButton(
              key: RushRoomScreen.leaveKey,
              label: RushRoomScreen.leaveLabel,
              expand: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
      child: Text(
        host ? RushRoomScreen.leaveHostBody : RushRoomScreen.leaveGuestBody,
        style: AppTypography.b3.copyWith(color: colors.textSecondary),
      ),
    );
  }
}

/// The student's friends, each with Invite (or where they stand).
class _InviteSheet extends ConsumerWidget {
  const _InviteSheet({required this.code});

  final String code;

  static const title = 'Invite friends';
  static const inviteLabel = 'Invite';
  static const invitedLabel = 'Invited';
  static const inRoomLabel = 'In the room';
  static const noFriends = 'No friends yet. Share the room code instead.';
  static Key inviteKeyOf(String id) => ValueKey('rush-invite-$id');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final friends = ref.watch(friendsProvider);
    final room = ref.watch(rushRoomProvider(code)).value;
    final controller = ref.read(rushRoomControllerProvider(code).notifier);
    final Widget content;
    if (friends.value case final list?) {
      content = list.isEmpty
          ? Text(
              noFriends,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            )
          : Column(
              children: [
                for (final friend in list)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        AppAvatar.letter(letter: friend.name),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            friend.name,
                            style: AppTypography.b2.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        _inviteButton(room, friend.id, controller),
                      ],
                    ),
                  ),
              ],
            );
    } else if (friends.hasError && !friends.isLoading) {
      content = ErrorState(onRetry: () => ref.invalidate(friendsProvider));
    } else {
      content = const Center(child: AppLoader());
    }
    return AppSheet(
      title: title,
      onClose: () => Navigator.of(context).pop(),
      child: content,
    );
  }

  Widget _inviteButton(
    RushRoom? room,
    String id,
    RushRoomController controller,
  ) {
    final state = room?.seatOf(id)?.state;
    if (state != null && state.isIn) {
      return const AppButton(
        label: inRoomLabel,
        size: AppButtonSize.small,
        style: AppButtonStyle.clear,
        onPressed: null,
      );
    }
    if (state == RushSeatState.invited) {
      return const AppButton(
        label: invitedLabel,
        size: AppButtonSize.small,
        style: AppButtonStyle.outline,
        onPressed: null,
      );
    }
    return AppButton(
      key: inviteKeyOf(id),
      label: inviteLabel,
      size: AppButtonSize.small,
      onPressed: room == null || room.isFull
          ? null
          : () => controller.invite(id),
    );
  }
}

/// The three levels of computer classmates; a tap adds one.
class _ComputerSheet extends StatelessWidget {
  const _ComputerSheet({required this.controller});

  final RushRoomController controller;

  static const title = 'Add a computer classmate';
  static String lineOf(RushLevel level) =>
      'Answers about ${(level.accuracy * 100).round()}% right';
  static Key levelKeyOf(RushLevel level) =>
      ValueKey('rush-computer-${level.name}');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppSheet(
      title: title,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        children: [
          for (final level in RushLevel.values)
            InkWell(
              key: levelKeyOf(level),
              borderRadius: BorderRadius.circular(AppRadii.md),
              onTap: () {
                unawaited(controller.addComputer(level));
                Navigator.of(context).pop();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    const AppAvatar.icon(
                      icon: AppIcons.bot,
                      backgroundColor: AppColors.sky500,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            level.label,
                            style: AppTypography.b2.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            lineOf(level),
                            style: AppTypography.b3.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(AppIcons.plus, color: colors.iconGrey),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
