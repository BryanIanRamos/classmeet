import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/groups.dart';
import '../../../../data/providers.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/group_providers.dart';
import '../widgets/text_entry_sheet.dart';

/// What a group's room shows (CF12 chips).
enum RoomTab {
  threads('Threads'),
  files('Files'),
  battles('Battles');

  const RoomTab(this.label);

  final String label;
}

/// A study group's room (v2 CF12, `/friends/group/:groupId`): the group's
/// name in the bar, Threads / Files / Battles chips, and on Threads the
/// topic split card, "Threads" (newest first; "View all" past three) and a
/// pinned "New thread".
///
/// A thread opens its page; "New thread" asks for its first message in a
/// sheet and opens it (both not drawn, GAP-70). Files open their reader
/// page; battles their lobby (CF13). Files and Battles are not drawn: rows
/// like the threads', with their own empty states.
///
/// Lo-fi kit → tokens (INC-97): chips `AppChip.choice`; the split card a
/// white AppCard (Grey-300, r16) with an S2 title and B1 topics over B3
/// Grey-500 names; "Threads" a SectionHeader with "View all"; rows the
/// planner's [PlanRow] (glyph by kind; drawn a book); "New thread" a Large
/// filled button (48; drawn 50).
class GroupRoomScreen extends ConsumerStatefulWidget {
  const GroupRoomScreen({super.key, required this.groupId});

  final String groupId;

  static const threadsTitle = 'Threads';
  static const viewAllLabel = 'View all';
  static const newThreadLabel = 'New thread';
  static const noThreadsTitle = 'No threads yet';
  static const noThreadsMessage =
      'Ask the group something, or say what you are reviewing.';
  static const noFilesTitle = 'No files yet';
  static const noFilesMessage = 'Notes and slides the group shares show here.';
  static const noBattlesTitle = 'No battles yet';
  static const noBattlesMessage =
      'Challenge a friend from the Friends list to start one.';

  static const newThreadTitle = 'New thread';
  static const newThreadField = 'Question or topic';
  static const newThreadPlaceholder = 'Who has the Week 5 notes?';
  static const postLabel = 'Post';
  static const postFailed = "Couldn't post the thread. Try again.";

  /// Threads shown before "View all".
  static const collapsedThreads = 3;

  /// The key of a room chip.
  static Key tabKeyOf(RoomTab tab) => ValueKey('room-tab-${tab.name}');

  /// The key of a thread's row.
  static Key threadKeyOf(String threadId) => ValueKey('thread-$threadId');

  @override
  ConsumerState<GroupRoomScreen> createState() => _GroupRoomScreenState();
}

class _GroupRoomScreenState extends ConsumerState<GroupRoomScreen> {
  var _tab = RoomTab.threads;
  var _showAll = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.friendsTab('groups'));
    }
  }

  Future<void> _newThread() async {
    final repo = ref.read(groupRepositoryProvider);
    final thread = await showAppSheet<GroupThread>(
      context,
      builder: (_) => TextEntrySheet<GroupThread>(
        title: GroupRoomScreen.newThreadTitle,
        label: GroupRoomScreen.newThreadField,
        placeholder: GroupRoomScreen.newThreadPlaceholder,
        actionLabel: GroupRoomScreen.postLabel,
        failedText: GroupRoomScreen.postFailed,
        submit: (title) => repo.createThread(widget.groupId, title),
      ),
    );
    if (thread == null || !mounted) return;
    ref.invalidate(groupRoomProvider(widget.groupId));
    await context.push(Routes.groupThread(widget.groupId, thread.id));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final view = ref.watch(groupRoomProvider(widget.groupId));
    final room = view.value;
    final Widget body;
    if (room != null) {
      body = _content(context, room);
    } else if (view.hasError && !view.isLoading) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ErrorState(
          onRetry: () => ref.invalidate(groupRoomProvider(widget.groupId)),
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
            AppNavbarTop(title: room?.group.name, onBack: _back),
            Expanded(child: body),
            if (room != null && _tab == RoomTab.threads)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: AppButton(
                  label: GroupRoomScreen.newThreadLabel,
                  expand: true,
                  onPressed: _newThread,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, GroupRoom room) {
    final now = ref.watch(clockProvider)();
    final blocks = <Widget>[
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final tab in RoomTab.values)
            AppChip.choice(
              key: GroupRoomScreen.tabKeyOf(tab),
              label: tab.label,
              selected: _tab == tab,
              onSelected: (_) => setState(() => _tab = tab),
            ),
        ],
      ),
      ...switch (_tab) {
        RoomTab.threads => _threads(room, now),
        RoomTab.files => _files(room, now),
        RoomTab.battles => _battles(room, now),
      },
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          block,
        ],
      ],
    );
  }

  List<Widget> _threads(GroupRoom room, DateTime now) {
    final threads = room.threads;
    final collapsed =
        !_showAll && threads.length > GroupRoomScreen.collapsedThreads;
    final shown = collapsed
        ? threads.take(GroupRoomScreen.collapsedThreads)
        : threads;
    return [
      if (room.split case final split?) _SplitCard(split: split),
      SectionHeader(
        title: GroupRoomScreen.threadsTitle,
        actionLabel: collapsed ? GroupRoomScreen.viewAllLabel : null,
        onActionTap: collapsed ? () => setState(() => _showAll = true) : null,
      ),
      if (threads.isEmpty)
        const EmptyState(
          title: GroupRoomScreen.noThreadsTitle,
          message: GroupRoomScreen.noThreadsMessage,
        ),
      for (final t in shown)
        PlanRow(
          key: GroupRoomScreen.threadKeyOf(t.id),
          icon: AppIcons.messageCircle,
          title: t.title,
          subtitle: threadLineOf(t, now),
          onTap: () => context.push(Routes.groupThread(widget.groupId, t.id)),
        ),
    ];
  }

  List<Widget> _files(GroupRoom room, DateTime now) {
    if (room.files.isEmpty) {
      return const [
        EmptyState(
          title: GroupRoomScreen.noFilesTitle,
          message: GroupRoomScreen.noFilesMessage,
        ),
      ];
    }
    return [
      for (final f in room.files)
        PlanRow(
          icon: AppIcons.fileText,
          title: f.title,
          subtitle: fileLineOf(f, now),
          onTap: switch (f.materialId) {
            final id? => () => context.push(Routes.reader(id)),
            null => null,
          },
        ),
    ];
  }

  List<Widget> _battles(GroupRoom room, DateTime now) {
    if (room.battles.isEmpty) {
      return const [
        EmptyState(
          title: GroupRoomScreen.noBattlesTitle,
          message: GroupRoomScreen.noBattlesMessage,
        ),
      ];
    }
    return [
      for (final b in room.battles)
        PlanRow(
          icon: AppIcons.swords,
          title: b.title,
          subtitle: battleLineOf(b, now),
          onTap: () => context.push(Routes.battleLobby(b.lobbyId)),
        ),
    ];
  }
}

/// CF12 "Topic split for Midterms": who reviews which topic.
class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.split});

  final TopicSplit split;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      color: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            split.title,
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          for (final row in split.rows) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.topic,
                    style: AppTypography.b1.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  row.assignee,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
