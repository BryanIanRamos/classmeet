import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../application/semester_rush_controller.dart';
import '../../application/semester_rush_rules.dart';
import 'rush_board.dart';
import 'rush_copy.dart';

/// The card each Semester Rush step sits in under the board: a title, a
/// line about it, and its own content.
class RushPanel extends StatelessWidget {
  const RushPanel({
    super.key,
    required this.title,
    this.body,
    this.children = const [],
  });

  final String title;
  final String? body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final body = this.body;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTypography.s1.copyWith(color: colors.textPrimary),
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              body,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
          ],
          if (children.isNotEmpty) const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

/// The user's turn: an item to use first (Extra die, a Trap here, a Swap
/// with a rival), then a difficulty.
class RushChoosePanel extends StatelessWidget {
  const RushChoosePanel({
    super.key,
    required this.state,
    required this.onUse,
    required this.onChoose,
  });

  final RushState state;
  final void Function(RushItem item, {String? target}) onUse;
  final ValueChanged<RushDifficulty> onChoose;

  static Key difficultyKey(RushDifficulty d) => ValueKey('rush-${d.name}');
  static Key itemKey(RushItem item, [String? target]) =>
      ValueKey('rush-use-${item.name}${target == null ? '' : '-$target'}');

  @override
  Widget build(BuildContext context) {
    final m = state.match;
    final uses = <Widget>[
      for (final item in const [RushItem.extraDie, RushItem.trap])
        if (m.canUse(item))
          AppButton(
            key: itemKey(item),
            label: RushCopy.useItemLabel(item),
            leadingIcon: RushLook.iconOfItem(item),
            style: AppButtonStyle.outline,
            size: AppButtonSize.small,
            onPressed: () => onUse(item),
          ),
      if (m.canUse(RushItem.swap))
        for (final rival in m.rivalsOf(RushState.you))
          AppButton(
            key: itemKey(RushItem.swap, rival.id),
            label: RushCopy.swapWith(rival.name),
            leadingIcon: RushLook.iconOfItem(RushItem.swap),
            style: AppButtonStyle.outline,
            size: AppButtonSize.small,
            onPressed: () => onUse(RushItem.swap, target: rival.id),
          ),
    ];
    return RushPanel(
      title: RushCopy.chooseTitle,
      body: RushCopy.chooseBody,
      children: [
        if (uses.isNotEmpty) ...[
          Text(
            RushCopy.itemsHeading,
            style: AppTypography.c1.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: uses,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        for (final d in RushDifficulty.values)
          if (state.difficulties.contains(d)) ...[
            AppListRow(
              key: difficultyKey(d),
              title: d.label,
              subtitleWidget: _Wrapping(RushCopy.difficultyLine(d)),
              leadingIcon: AppIcons.dices,
              showChevron: true,
              onTap: () => onChoose(d),
            ),
            if (d != RushDifficulty.values.last)
              const SizedBox(height: AppSpacing.xs),
          ],
      ],
    );
  }
}

/// A Duel's rival or Group Study's partner to pick.
class RushPickPanel extends StatelessWidget {
  const RushPickPanel({super.key, required this.state, required this.onPick});

  final RushState state;
  final ValueChanged<String> onPick;

  static Key playerKey(String id) => ValueKey('rush-pick-$id');

  @override
  Widget build(BuildContext context) {
    final pick = state.pick!;
    final m = state.match;
    final rivals = m.rivalsOf(RushState.you);
    return RushPanel(
      title: RushCopy.pickTitle(pick),
      body: RushCopy.pickBody(pick),
      children: [
        for (final p in rivals) ...[
          AppListRow(
            key: playerKey(p.id),
            title: p.name,
            subtitleWidget: _Wrapping(
              [
                RushCopy.scoreOf(p),
                if (p.level case final level?) level.label,
                if (m.bountyHolder == p.id) 'Bounty',
              ].join(' · '),
            ),
            leading: RushToken(id: p.id, size: RushToken.tokenSize * 2),
            showChevron: true,
            onTap: () => onPick(p.id),
          ),
          if (p != rivals.last) const SizedBox(height: AppSpacing.xs),
        ],
      ],
    );
  }
}

/// An event card the user drew.
class RushEventPanel extends StatelessWidget {
  const RushEventPanel({
    super.key,
    required this.card,
    required this.onContinue,
  });

  final RushEventCard card;
  final VoidCallback onContinue;

  static const continueKey = ValueKey('rush-event-continue');

  @override
  Widget build(BuildContext context) => RushPanel(
    title: RushCopy.eventTitle(card),
    body: card.description,
    children: [
      AppButton(
        key: continueKey,
        label: RushCopy.continueLabel,
        expand: true,
        onPressed: onContinue,
      ),
    ],
  );
}

/// The Canteen: the items (each with its price and a Buy button), a
/// Credit, and leaving.
class RushShopPanel extends StatelessWidget {
  const RushShopPanel({
    super.key,
    required this.state,
    required this.onBuy,
    required this.onBuyCredit,
    required this.onLeave,
  });

  final RushState state;
  final ValueChanged<RushItem> onBuy;
  final VoidCallback onBuyCredit;
  final VoidCallback onLeave;

  static Key buyKey(RushItem item) => ValueKey('rush-buy-${item.name}');
  static const creditKey = ValueKey('rush-buy-credit');
  static const leaveKey = ValueKey('rush-leave');

  @override
  Widget build(BuildContext context) {
    final m = state.match;
    return RushPanel(
      title: RushCopy.canteenTitle,
      body: RushCopy.canteenBody(state.me),
      children: [
        AppListRow(
          title: RushCopy.creditTitle,
          subtitleWidget: _Wrapping(
            '${RushCopy.priceOf(RushRules.creditPrice)} · '
            '${RushCopy.creditLine}',
          ),
          leadingIcon: AppIcons.graduationCap,
          trailing: AppButton(
            key: creditKey,
            label: RushCopy.buyLabel,
            size: AppButtonSize.small,
            onPressed: m.canBuyCredit(RushState.you) ? onBuyCredit : null,
          ),
        ),
        for (final item in RushItem.values) ...[
          const SizedBox(height: AppSpacing.xs),
          AppListRow(
            title: item.label,
            subtitleWidget: _Wrapping(
              '${RushCopy.priceOf(item.price)} · ${item.description}',
            ),
            leadingIcon: RushLook.iconOfItem(item),
            trailing: AppButton(
              key: buyKey(item),
              label: RushCopy.buyLabel,
              size: AppButtonSize.small,
              style: AppButtonStyle.outline,
              onPressed: m.canBuy(RushState.you, item)
                  ? () => onBuy(item)
                  : null,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppButton(
          key: leaveKey,
          label: RushCopy.leaveLabel,
          expand: true,
          onPressed: onLeave,
        ),
      ],
    );
  }
}

/// What a turn did, line by line, and "Next turn".
class RushSummaryPanel extends StatelessWidget {
  const RushSummaryPanel({
    super.key,
    required this.state,
    required this.onContinue,
  });

  final RushState state;
  final VoidCallback onContinue;

  static const continueKey = ValueKey('rush-next-turn');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final m = state.match;
    final lines = [for (final n in state.turnNotes) RushCopy.noteText(m, n)];
    return RushPanel(
      title: RushCopy.turnOf(m, m.active.id),
      children: [
        if (lines.isEmpty)
          Text(
            RushCopy.nothingHappened,
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              line,
              style: AppTypography.b3.copyWith(color: colors.textPrimary),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        AppButton(
          key: continueKey,
          label: RushCopy.nextTurnLabel,
          expand: true,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

/// The items the user carries, under the board.
class RushItemsLine extends StatelessWidget {
  const RushItemsLine({super.key, required this.items});

  final List<RushItem> items;

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: items.isEmpty
          ? 'Your items: none'
          : 'Your items: ${[for (final i in items) i.label].join(', ')}',
      excludeSemantics: true,
      child: Row(
        children: [
          Text(
            'Your items',
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (items.isEmpty)
            Text(
              'None yet',
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
          for (final item in items) ...[
            Icon(
              RushLook.iconOfItem(item),
              size: _iconSize,
              color: AppColors.sage500,
            ),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.c1.copyWith(color: colors.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

/// A list row's subtitle that wraps instead of cutting off: the rows here
/// carry prices and rules worth reading whole.
class _Wrapping extends StatelessWidget {
  const _Wrapping(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.c1.copyWith(color: context.colors.textSecondary),
  );
}
