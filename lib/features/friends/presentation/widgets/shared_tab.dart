import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/clock.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/sharing.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/sharing_providers.dart';

/// The Friends tab's "Shared with me" list (v2 CF10, `?tab=shared`): the
/// All / Quizzes / Reviewers / Flashcards chips and a row per shared item,
/// newest first.
///
/// A challenge opens its quiz's setup, a quiz its setup, a reviewer its
/// reader page and flashcards their deck. Shared items not saved on this
/// phone have nothing to open yet (GAP-69): a tap says so above the list.
///
/// Lo-fi kit → tokens (INC-96): chips `AppChip.choice` 8 apart, rows the
/// planner's [PlanRow] (44 Sage-100 tile, S2 title, B3 Grey-500 line,
/// chevron), 12 apart; the tile's glyph tells the kind (drawn a book or a
/// calendar at random).
class SharedTab extends ConsumerStatefulWidget {
  const SharedTab({super.key});

  static const allLabel = 'All';
  static const emptyTitle = 'Nothing shared yet';
  static const emptyMessage =
      'Quizzes, reviewers and flashcards your friends and classes share '
      'show here.';
  static const noneOfKindMessage = 'Try another filter.';
  static const notSavedMessage =
      'Shared items that aren’t saved on this phone open in a later update.';

  static const _gap = AppSpacing.sm;

  /// "No quizzes shared yet".
  static String noneOfKindOf(SharedKind kind) =>
      'No ${kind.plural.toLowerCase()} shared yet';

  /// "DS Midterm Practice isn’t on this phone yet".
  static String notSavedTitleOf(SharedItem item) =>
      '${item.title} isn’t on this phone yet';

  /// The key of a kind chip; null is "All".
  static Key kindKeyOf(SharedKind? kind) =>
      ValueKey('shared-kind-${kind?.name ?? 'all'}');

  /// The key of a shared item's row.
  static Key rowKeyOf(String itemId) => ValueKey('shared-$itemId');

  /// The tile glyph of [item].
  static IconData iconOf(SharedItem item) => item.challenge != null
      ? AppIcons.trophy
      : switch (item.kind) {
          SharedKind.quiz => AppIcons.notebookPen,
          SharedKind.reviewer => AppIcons.bookOpen,
          SharedKind.flashcards => AppIcons.layers,
        };

  /// Where [item] opens; null when it isn't on this phone.
  static String? routeOf(SharedItem item) => switch (item.targetId) {
    null => null,
    final id => switch (item.kind) {
      SharedKind.quiz => Routes.quizSetup(id),
      SharedKind.reviewer => Routes.reader(id),
      SharedKind.flashcards => Routes.flashcards(id),
    },
  };

  @override
  ConsumerState<SharedTab> createState() => _SharedTabState();
}

class _SharedTabState extends ConsumerState<SharedTab> {
  SharedKind? _kind;
  SharedItem? _notSaved;

  void _open(SharedItem item) {
    final route = SharedTab.routeOf(item);
    if (route == null) {
      setState(() => _notSaved = item);
      return;
    }
    setState(() => _notSaved = null);
    context.push(route);
  }

  List<Widget> _rows(List<SharedItem> items) {
    if (items.isEmpty) {
      return const [
        EmptyState(
          title: SharedTab.emptyTitle,
          message: SharedTab.emptyMessage,
        ),
      ];
    }
    final shown = sharedOfKind(items, _kind);
    if (shown.isEmpty) {
      return [
        EmptyState(
          title: SharedTab.noneOfKindOf(_kind!),
          message: SharedTab.noneOfKindMessage,
        ),
      ];
    }
    final now = ref.watch(clockProvider)();
    return [
      for (final item in shown)
        PlanRow(
          key: SharedTab.rowKeyOf(item.id),
          icon: SharedTab.iconOf(item),
          title: sharedTitleOf(item),
          subtitle: sharedLineOf(item, now),
          onTap: () => _open(item),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(sharedWithMeProvider);
    final List<Widget> rows;
    if (view.value case final items?) {
      rows = _rows(items);
    } else if (view.hasError && !view.isLoading) {
      rows = [ErrorState(onRetry: () => ref.invalidate(sharedWithMeProvider))];
    } else {
      rows = const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(child: AppLoader()),
        ),
      ];
    }

    final blocks = <Widget>[
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final kind in [null, ...SharedKind.values])
            AppChip.choice(
              key: SharedTab.kindKeyOf(kind),
              label: kind?.plural ?? SharedTab.allLabel,
              selected: _kind == kind,
              onSelected: (_) => setState(() => _kind = kind),
            ),
        ],
      ),
      if (_notSaved case final item?)
        AppAlert(
          title: SharedTab.notSavedTitleOf(item),
          message: SharedTab.notSavedMessage,
          tone: AppAlertTone.info,
          onClose: () => setState(() => _notSaved = null),
        ),
      ...rows,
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
          if (i > 0) const SizedBox(height: SharedTab._gap),
          block,
        ],
      ],
    );
  }
}
