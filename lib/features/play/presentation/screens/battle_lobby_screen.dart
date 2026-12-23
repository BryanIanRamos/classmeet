import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/groups.dart';
import '../../application/battle_providers.dart';

/// A quiz battle lobby (v2 CF13, `/play/battle/:lobbyId`), from CF8
/// "Challenge" and a group's Battles: the subject, scope and length, a
/// card per player (ready, or "Waiting…" while the invite is out), the
/// settings, "Start battle (3 of 4 ready)" and "Invite via Messenger".
///
/// Starting needs two ready players and opens the live battle, which is
/// not designed yet (GAP-15, coming soon). The invite copies a message
/// (no Messenger link yet, GAP-71). The settings are fixed (not drawn as
/// choices).
///
/// Lo-fi kit → tokens (INC-98): the line B3 Grey-500; player cards white
/// AppCards (Grey-300, r16) two to a row, 12 apart, with a 56 Sage-100
/// avatar (user glyph; drawn blank), the name S2 and the state B3 Grey-500;
/// "Settings" a SectionHeader; the settings Sage-500 pills (r20, B4 white,
/// drawn chips); Large buttons (48; drawn 50/53).
class BattleLobbyScreen extends ConsumerStatefulWidget {
  const BattleLobbyScreen({super.key, required this.lobbyId});

  final String lobbyId;

  static const title = 'Quiz battle';
  static const settingsTitle = 'Settings';
  static const readyLabel = 'Ready';
  static const waitingLabel = 'Waiting…';
  static const inviteLabel = 'Invite via Messenger';
  static const copiedNote = 'Invite copied. Paste it in Messenger or any chat.';
  static const needMoreNote = 'The battle starts once two players are ready.';

  /// Size of a player's avatar.
  static const avatarSize = 56.0;
  static const _glyphSize = 26.0;

  /// Ready players needed to start.
  static const minReady = 2;

  /// "ITE 13 · Week 1 to 4 · 15 questions".
  static String lineOf(BattleLobby lobby) =>
      '${lobby.subject} · ${lobby.scope} · '
      '${countNoun(lobby.questions, 'question')}';

  /// "Start battle (3 of 4 ready)".
  static String startLabelOf(BattleLobby lobby) =>
      'Start battle (${lobby.readyCount} of ${lobby.players.length} ready)';

  /// "15 questions", "20 sec each", "Mixed types".
  static List<String> settingsOf(BattleLobby lobby) => [
    countNoun(lobby.questions, 'question'),
    '${lobby.secondsEach} sec each',
    lobby.typesLabel,
  ];

  /// "Invite sent to Joshua".
  static String invitedOf(BattlePlayer player) =>
      'Invite sent to ${player.name}';

  /// What "Invite via Messenger" copies.
  static String inviteTextOf(BattleLobby lobby) =>
      'Join my quiz battle on ClassMeet: ${lobby.subject} · ${lobby.scope}, '
      '${countNoun(lobby.questions, 'question')}, '
      '${lobby.secondsEach} seconds each.';

  /// The key of a player's card.
  static Key playerKeyOf(String name) => ValueKey('battle-player-$name');

  @override
  ConsumerState<BattleLobbyScreen> createState() => _BattleLobbyScreenState();
}

class _BattleLobbyScreenState extends ConsumerState<BattleLobbyScreen> {
  var _copied = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  Future<void> _invite(BattleLobby lobby) async {
    await Clipboard.setData(
      ClipboardData(text: BattleLobbyScreen.inviteTextOf(lobby)),
    );
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(battleLobbyProvider(widget.lobbyId));
    final lobby = view.value;
    final Widget body;
    if (lobby != null) {
      body = _content(context, lobby);
    } else if (view.hasError && !view.isLoading) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ErrorState(
          onRetry: () => ref.invalidate(battleLobbyProvider(widget.lobbyId)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }
    final canStart =
        lobby != null && lobby.readyCount >= BattleLobbyScreen.minReady;
    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: BattleLobbyScreen.title, onBack: _back),
            Expanded(child: body),
            if (lobby != null)
              Padding(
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
                    if (_copied || !canStart) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _copied
                              ? BattleLobbyScreen.copiedNote
                              : BattleLobbyScreen.needMoreNote,
                          textAlign: TextAlign.center,
                          style: AppTypography.c1.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    AppButton(
                      label: BattleLobbyScreen.startLabelOf(lobby),
                      expand: true,
                      onPressed: canStart
                          ? () => context.push(Routes.quizBattle)
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: BattleLobbyScreen.inviteLabel,
                      style: AppButtonStyle.outline,
                      expand: true,
                      onPressed: () => _invite(lobby),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, BattleLobby lobby) {
    final colors = context.colors;
    final players = lobby.players;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        Text(
          BattleLobbyScreen.lineOf(lobby),
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
        for (var i = 0; i < players.length; i += 2) ...[
          const SizedBox(height: AppSpacing.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _PlayerCard(player: players[i])),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: i + 1 < players.length
                      ? _PlayerCard(player: players[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        const SectionHeader(title: BattleLobbyScreen.settingsTitle),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final s in BattleLobbyScreen.settingsOf(lobby))
              _SettingPill(label: s),
          ],
        ),
      ],
    );
  }
}

/// A seat in the lobby: the avatar, the name and whether they are in.
class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.player});

  final BattlePlayer player;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ready = player.state == BattlePlayerState.ready;
    final name = ready ? player.name : BattleLobbyScreen.waitingLabel;
    final state = ready
        ? BattleLobbyScreen.readyLabel
        : BattleLobbyScreen.invitedOf(player);
    return Semantics(
      label: '$name, $state',
      excludeSemantics: true,
      child: AppCard(
        key: BattleLobbyScreen.playerKeyOf(player.name),
        color: AppColors.white,
        child: Column(
          children: [
            Container(
              width: BattleLobbyScreen.avatarSize,
              height: BattleLobbyScreen.avatarSize,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.sage100,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.user,
                size: BattleLobbyScreen._glyphSize,
                color: AppColors.plume500,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              name,
              textAlign: TextAlign.center,
              style: AppTypography.s2.copyWith(
                color: ready ? colors.textPrimary : colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              state,
              textAlign: TextAlign.center,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// A fixed battle setting: a Sage-500 pill with white text.
class _SettingPill extends StatelessWidget {
  const _SettingPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.sage500,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Text(
        label,
        style: AppTypography.b4.copyWith(color: AppColors.white),
      ),
    );
  }
}
