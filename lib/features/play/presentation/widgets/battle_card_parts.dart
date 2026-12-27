import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../application/battle_cards.dart';
import '../../application/power_cards.dart';
import '../../application/quiz_battle_controller.dart';
import 'power_card.dart';
import 'streak_run_parts.dart';

/// The parts of a Quiz Battle's cards (D-40, no Figma frame, INC-112):
/// the path of stops and questions, each side's points, cards and effects,
/// and the card stop. Built from the Boss Fight's spell chips' look: Sage
/// for the user's choices, grey for the rest.

/// A card's glyph.
IconData battleCardIcon(BattleCard card) => switch (card) {
  BattleCard.shield => AppIcons.shield,
  BattleCard.freeze => AppIcons.snowflake,
  BattleCard.hint => AppIcons.lightbulb,
  BattleCard.heal => AppIcons.heartPlus,
  BattleCard.strike => AppIcons.swords,
  BattleCard.reverse => AppIcons.reply,
  BattleCard.powerStrike => AppIcons.zap,
};

/// The match as a path (D-40): card stops as small squares, questions as
/// dots, the one on screen filled. It shows a window around where the match
/// is, as the path goes on until someone is out of hearts.
class BattlePath extends StatelessWidget {
  const BattlePath({super.key, required this.questionNo, required this.atStop});

  /// The question on screen, or the one after the stop.
  final int questionNo;
  final bool atStop;

  static const before = 3;
  static const shown = 11;
  static const dotSize = 10.0;
  static const nowDotSize = 14.0;
  static const stopSize = 20.0;
  static const stopIconSize = 12.0;
  static const lineHeight = 2.0;

  /// The path from question 1: true for a stop, false for a question, with
  /// the question each belongs to.
  static List<(bool, int)> entriesUpTo(int lastQuestion) => [
    for (var q = 1; q <= lastQuestion; q++) ...[
      if (BattleCardRules.stopBefore(q)) (true, q),
      (false, q),
    ],
  ];

  /// "Question 5. Card stop after it." for a screen reader.
  static String describe(int questionNo, bool atStop) {
    if (atStop) {
      return 'Card stop ${BattleCardRules.stopNoBefore(questionNo)}, '
          'before question $questionNo.';
    }
    var next = questionNo + 1;
    while (!BattleCardRules.stopBefore(next)) {
      next++;
    }
    final gap = next - questionNo - 1;
    return 'Question $questionNo. '
        '${gap == 0 ? 'Card stop after it.' : 'Card stop in ${countNoun(gap, 'more question')}.'}';
  }

  @override
  Widget build(BuildContext context) {
    final all = entriesUpTo(questionNo + shown);
    final now = all.indexOf((atStop, questionNo));
    final start = (now - before).clamp(0, all.length - shown);
    final window = all.sublist(start, start + shown);
    final children = <Widget>[];
    for (var i = 0; i < window.length; i++) {
      final at = start + i;
      final (stop, _) = window[i];
      final done = at < now;
      if (i > 0) {
        children.add(
          Expanded(
            child: Container(
              height: lineHeight,
              color: at <= now ? AppColors.sage300 : AppColors.grey300,
            ),
          ),
        );
      }
      children.add(_node(stop: stop, done: done, current: at == now));
    }
    return Semantics(
      label: describe(questionNo, atStop),
      excludeSemantics: true,
      child: Row(children: children),
    );
  }

  Widget _node({
    required bool stop,
    required bool done,
    required bool current,
  }) {
    final fill = current
        ? AppColors.sage500
        : done
        ? AppColors.sage300
        : AppColors.white;
    final border = current || done ? fill : AppColors.grey300;
    if (stop) {
      return Container(
        width: stopSize,
        height: stopSize,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadii.xs),
          border: Border.all(color: border, width: lineHeight),
        ),
        child: Icon(
          AppIcons.layers,
          size: stopIconSize,
          color: current || done ? AppColors.onFill : AppColors.grey500,
        ),
      );
    }
    final size = current ? nowDotSize : dotSize;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: lineHeight),
      ),
    );
  }
}

/// Both sides under the arena: points, the number of cards (the friend's
/// cards stay hidden) and the effects that are on.
class BattleSides extends StatelessWidget {
  const BattleSides({super.key, required this.battle});

  final QuizBattleState battle;

  static const iconSize = 14.0;

  /// "6 points · 2 cards".
  static String lineOf(BattleSide side) =>
      '${countNoun(side.points, 'point')} · ${countNoun(side.hand.length, 'card')}';

  /// The effects on [side] (frozen by the other's Freeze included).
  static List<String> effectsOf(BattleSide side) => [
    if (side.shield) BattleCard.shield.label,
    if (side.reverse) BattleCard.reverse.label,
    if (side.power) BattleCard.powerStrike.label,
    if (side.hinted) BattleCard.hint.label,
    if (side.frozen) 'Frozen',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _SideLine(
            name: 'You',
            side: battle.me,
            alignment: CrossAxisAlignment.start,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _SideLine(
            name: battle.rivalFirstName,
            side: battle.rival,
            alignment: CrossAxisAlignment.end,
          ),
        ),
      ],
    );
  }
}

class _SideLine extends StatelessWidget {
  const _SideLine({
    required this.name,
    required this.side,
    required this.alignment,
  });

  final String name;
  final BattleSide side;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final effects = BattleSides.effectsOf(side);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                AppIcons.coins,
                size: BattleSides.iconSize,
                color: AppColors.talon500,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  '$name: ${BattleSides.lineOf(side)}',
                  style: AppTypography.c1Bold.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (effects.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.xxs,
              runSpacing: AppSpacing.xxs,
              alignment: alignment == CrossAxisAlignment.end
                  ? WrapAlignment.end
                  : WrapAlignment.start,
              children: [
                for (final effect in effects)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xxs / 2,
                    ),
                    decoration: BoxDecoration(
                      color: effect == 'Frozen'
                          ? AppColors.sky50
                          : AppColors.sage50,
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                    ),
                    child: Text(
                      effect,
                      style: AppTypography.c2.copyWith(
                        color: AppColors.grey900,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A card as a row: its glyph, name and what it does, and [trailing] (a
/// price to buy it, or that it is picked). [selected] fills it Sage-50
/// with a Sage border; [onTap] null greys it.
class BattleCardRow extends StatelessWidget {
  const BattleCardRow({
    super.key,
    required this.card,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.note,
  });

  final BattleCard card;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  /// Why it can't be played now, under its effect.
  final String? note;

  static const glyphBox = 36.0;
  static const glyphSize = 18.0;
  static const borderWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final note = this.note;
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: Material(
        color: selected ? AppColors.sage50 : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(
            color: selected ? AppColors.sage500 : AppColors.grey300,
            width: borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: glyphBox,
                  height: glyphBox,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.sage500 : AppColors.sage50,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  child: Icon(
                    battleCardIcon(card),
                    size: glyphSize,
                    color: selected ? AppColors.onFill : AppColors.sage700,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.label,
                        style: AppTypography.b3.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        card.effect,
                        style: AppTypography.c1.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      if (note != null)
                        Text(
                          note,
                          style: AppTypography.c1.copyWith(
                            color: AppColors.ember700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A card stop (D-40): its title and clock, the offers with their prices,
/// the hand to pick the card to play from, and Ready; then "Waiting for
/// Ara", and once both are done, the cards both played and what they did.
class BattleStopPanel extends StatelessWidget {
  const BattleStopPanel({
    super.key,
    required this.battle,
    required this.canBuy,
    required this.onBuy,
    required this.onChoose,
    required this.onReady,
    this.onInspect,
  });

  final QuizBattleState battle;
  final bool Function(int offer) canBuy;
  final ValueChanged<int> onBuy;
  final ValueChanged<BattleCard?> onChoose;
  final VoidCallback onReady;

  /// An offer's card is tapped: show it in full (D-47).
  final ValueChanged<BattleCard>? onInspect;

  static const revealKey = ValueKey('quiz-battle-stop-reveal');
  static const readyKey = ValueKey('quiz-battle-stop-ready');
  static Key offerKey(int i) => ValueKey('quiz-battle-offer-$i');
  static Key buyKey(int i) => ValueKey('quiz-battle-buy-$i');
  static Key handKey(int i) => ValueKey('quiz-battle-hand-$i');

  static const offersTitle = 'Offers';
  static const boughtLabel = 'Bought';
  static const takeLabel = 'Take';
  static const readyLabel = 'Ready';
  static const keepLabel = 'Keep my cards';
  static const emptyHand = 'No cards yet. Buy one above, or go on.';
  static const onAlready = 'Already on';
  static const fullHearts = 'Your hearts are full';
  static const frozenAlready = 'Already frozen';
  static const handFullNote = 'Your hand is full: play a card to make room.';

  /// "Pick a free card", "Card stop 2".
  static String titleOf(BattleStop stop) =>
      stop.free ? 'Pick a free card' : 'Card stop ${stop.no}';

  /// What to do here.
  static String lineOf(BattleStop stop) => stop.free
      ? 'Take one card for free. Play it now or keep it for later.'
      : 'Buy cards with your points. Play one, or keep them for later.';

  /// "Your hand (2/3)".
  static String handTitleOf(BattleSide me) =>
      'Your hand (${me.hand.length}/${BattleCardRules.handLimit})';

  /// "Buy · 2".
  static String buyLabelOf(int price) => 'Buy · $price';

  /// "Play Shield", "Keep my cards", "Ready".
  static String readyLabelOf(QuizBattleState b) {
    final play = b.stop!.play;
    if (play != null) return 'Play ${play.label}';
    return b.me.hand.isEmpty ? readyLabel : keepLabel;
  }

  /// "8 seconds left".
  static String clockOf(QuizBattleState b) =>
      '${countNoun(b.secondsLeft, 'second')} left';

  /// "You played Shield", "You kept your cards".
  static String myPlayOf(BattleStop stop) => switch (stop.myPlayed) {
    final card? => 'You played ${card.label}',
    null => 'You kept your cards',
  };

  /// "Ara played Strike", "Ara played no card".
  static String rivalPlayOf(QuizBattleState b) => switch (b.stop!.rivalPlayed) {
    final card? => '${b.rivalFirstName} played ${card.label}',
    null => '${b.rivalFirstName} played no card',
  };

  /// Why the user can't play [card] now; null if they can.
  static String? whyNotOf(BattleCard card, QuizBattleState b) {
    if (b.me.canPlay(card, b.rival)) return null;
    return switch (card) {
      BattleCard.heal => fullHearts,
      BattleCard.freeze => frozenAlready,
      _ => onAlready,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final stop = battle.stop!;
    final me = battle.me;
    final choosing = !stop.ready && !stop.revealed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            titleOf(stop),
            style: AppTypography.h5.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          lineOf(stop),
          style: AppTypography.b3.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (!stop.revealed)
          StreakClockBar(
            secondsLeft: battle.secondsLeft,
            label: clockOf(battle),
          ),
        if (stop.revealed)
          _Reveal(battle: battle)
        else ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            offersTitle,
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          // The offers as cards (D-47), three across; a tap shows one in
          // full, with what it does.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < stop.offers.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: PowerCardView(
                    key: offerKey(i),
                    card: PowerCard.card(stop.offers[i]),
                    size: PowerCardSize.small,
                    selected: stop.bought.contains(i),
                    onTap: onInspect == null
                        ? null
                        : () => onInspect!(stop.offers[i]),
                    footer: stop.bought.contains(i)
                        ? Text(
                            boughtLabel,
                            textAlign: TextAlign.center,
                            style: AppTypography.c1Bold.copyWith(
                              color: AppColors.sprout900,
                            ),
                          )
                        : AppButton(
                            key: buyKey(i),
                            label: stop.free
                                ? takeLabel
                                : buyLabelOf(stop.priceOf(i)),
                            size: AppButtonSize.small,
                            expand: true,
                            onPressed: choosing && canBuy(i)
                                ? () => onBuy(i)
                                : null,
                          ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            handTitleOf(me),
            style: AppTypography.s2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (me.hand.isEmpty)
            Text(
              emptyHand,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
          if (me.handFull && choosing) ...[
            Text(
              handFullNote,
              style: AppTypography.c1.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          for (var i = 0; i < me.hand.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.xs),
            _handRow(i, choosing),
          ],
          const SizedBox(height: AppSpacing.md),
          if (choosing)
            AppButton(
              key: readyKey,
              label: readyLabelOf(battle),
              expand: true,
              onPressed: onReady,
            )
          else
            Text(
              'Waiting for ${battle.rivalFirstName}',
              textAlign: TextAlign.center,
              style: AppTypography.b3.copyWith(color: colors.textSecondary),
            ),
        ],
      ],
    );
  }

  Widget _handRow(int i, bool choosing) {
    final card = battle.me.hand[i];
    final stop = battle.stop!;
    // The first card like the one to play is the one picked.
    final picked = stop.play == card && battle.me.hand.indexOf(card) == i;
    final whyNot = whyNotOf(card, battle);
    return BattleCardRow(
      key: handKey(i),
      card: card,
      selected: picked,
      note: whyNot,
      trailing: picked
          ? const Icon(AppIcons.circleCheck, color: AppColors.sage500)
          : null,
      onTap: choosing && whyNot == null
          ? () => onChoose(picked ? null : card)
          : null,
    );
  }
}

/// Both cards, and what the Strikes did.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.battle});

  final QuizBattleState battle;

  @override
  Widget build(BuildContext context) {
    final stop = battle.stop!;
    return Semantics(
      key: BattleStopPanel.revealKey,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Played(
                    card: stop.myPlayed,
                    text: BattleStopPanel.myPlayOf(stop),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _Played(
                    card: stop.rivalPlayed,
                    text: BattleStopPanel.rivalPlayOf(battle),
                  ),
                ),
              ],
            ),
            for (final hit in stop.hits) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                battleHitLineOf(hit, battle.rivalFirstName),
                style: AppTypography.c1.copyWith(color: AppColors.grey900),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Played extends StatelessWidget {
  const _Played({required this.card, required this.text});

  final BattleCard? card;
  final String text;

  @override
  Widget build(BuildContext context) {
    final card = this.card;
    return Row(
      children: [
        Container(
          width: BattleCardRow.glyphBox,
          height: BattleCardRow.glyphBox,
          decoration: BoxDecoration(
            color: card == null ? AppColors.grey100 : AppColors.sage500,
            borderRadius: BorderRadius.circular(AppRadii.xs),
          ),
          child: Icon(
            card == null ? AppIcons.minus : battleCardIcon(card),
            size: BattleCardRow.glyphSize,
            color: card == null ? AppColors.grey500 : AppColors.onFill,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: AppTypography.c1Bold.copyWith(color: AppColors.grey900),
          ),
        ),
      ],
    );
  }
}

/// What [hit] did, for [rival]: "Ara loses a heart.", "Your Strike: Ara's
/// Shield blocked it.", "Ara's Reverse sent it back: you lose 2 hearts.",
/// "Your Reverse sent Ara's Strike back: Ara loses a heart."
String battleHitLineOf(BattleHit hit, String rival) {
  String hearts(int n) => n == 1 ? 'a heart' : '$n hearts';
  // "You lose" and "Your Shield" go on in lower case; a name does not.
  String inLine(String s) => s.startsWith('You') ? 'y${s.substring(1)}' : s;
  final what = hit.blocked
      ? (hit.onMe ? 'Your Shield blocked it.' : "$rival's Shield blocked it.")
      : (hit.onMe
            ? 'You lose ${hearts(hit.hearts)}.'
            : '$rival loses ${hearts(hit.hearts)}.');
  final strike = hit.byMe ? 'Your Strike' : "$rival's Strike";
  if (hit.returned) {
    // The Reverse was on the side the hit ended away from.
    final reverse = hit.onMe ? "$rival's Reverse" : 'Your Reverse';
    final sent = hit.card
        ? '$reverse sent ${inLine(strike)} back'
        : '$reverse sent it back';
    return '$sent: ${inLine(what)}';
  }
  return hit.card ? '$strike: ${inLine(what)}' : what;
}
