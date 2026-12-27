import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/illustrated_card.dart';
import '../../../../data/models/login_reward.dart';
import 'play_hub_reward_day.dart';

/// "Daily login rewards" on the Play hub (frame 122, "Frame 1322"): a gift,
/// the title and the "Day 3 of 7" badge over the strip of seven days.
///
/// 394×122 on the 428 frame: Sage-50 fill, Sage-300 border, radius 16. The
/// 360 wide content sits 17 from the sides and 12 from the top and bottom:
/// the 32 tall header row (a 32 slot holding the 24 gift, 12, the title in S1
/// Sage-500, and the badge: 10 SemiBold white on a 20 tall Sage-300 pill with
/// 6 at the sides), 10 of space, then the 56 tall strip. The art
/// (clouds and Ollie, `play_login_rewards`) arrives with the manual exports
/// (1.8): pass it as [art]; until then the card is plain Sage-50.
///
/// A [PlayHubRewardDay] per day of [week], sharing the strip's width equally
/// (Figma spaces 40 wide circles 11 apart; equal slots land within 1.5 of
/// that at 428 and still fit at 360). The look follows the data: a claimed
/// day is checked, the day marked as a gift is the big reward, the others are
/// still to come. The line behind the circles is Sage-300 up to the middle
/// of the first day not yet claimed (the design's day 4) and white after it.
/// The badge counts the current day among the days of the week. The card is
/// static: there is nothing to claim here (no design, no repository call).
class PlayHubLoginRewards extends StatelessWidget {
  const PlayHubLoginRewards({super.key, required this.week, this.art});

  final LoginRewardWeek week;

  /// Text-free card art (manual export 1.8); null shows the plain fill.
  final AppImage? art;

  static const title = 'Daily login rewards';

  /// The content starts 16 in from the card's edge, plus the 1 the border
  /// covers ([IllustratedCard] draws it over the padding).
  static const _insetX = AppSpacing.md + IllustratedCard.borderWidth;
  static const _insetY = AppSpacing.sm;

  /// Space between the header row and the strip (spec "Frame 1321": gap 10).
  static const _rowGap = 10.0;

  /// The slot of the gift and its glyph (spec "Frame 1144": 32 and 24).
  static const giftSlot = 32.0;
  static const giftSize = 24.0;

  /// Space between the gift and the title (spec "Frame 1276": gap 12), and
  /// between the title and the badge (the spec has none; a narrow phone needs
  /// it).
  static const _giftGap = AppSpacing.sm;
  static const _badgeGap = 10.0;

  /// Height of the badge (spec "Frame 1312": 3 + the 14 tall line + 3) and the
  /// padding at its sides. The text is 10/14 SemiBold, a step the type scale
  /// lacks: Button/Tiny has the size and weight, so the pill keeps its height
  /// itself rather than taking it from the 12 tall line.
  static const badgeHeight = 20.0;
  static const _badgePadding = EdgeInsets.symmetric(horizontal: 6);

  /// The badge's text, "Day 3 of 7". The current day stays within the week.
  static String badgeLabel(LoginRewardWeek week) {
    final total = week.days.length;
    final day = math.max(1, math.min(week.currentDay, total));
    return 'Day $day of $total';
  }

  /// How [day] looks: claimed, the big reward at the end, or still to come.
  static PlayHubRewardLook lookOf(LoginRewardDay day) => day.isClaimed
      ? PlayHubRewardLook.claimed
      : day.isGift
      ? PlayHubRewardLook.grand
      : PlayHubRewardLook.upcoming;

  /// What a screen reader says for [day]: claimed, or what it will bring.
  static String semanticLabelOf(LoginRewardDay day) {
    final name = PlayHubRewardDay.labelFor(day.day);
    if (day.isClaimed) return '$name, claimed';
    if (day.rewardStudyPoints > 0) {
      return '$name, ${countNoun(day.rewardStudyPoints, 'study point')}';
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppSemanticColors.fixedLight;
    final days = week.days;
    final claimed = days.where((d) => d.isClaimed).length;
    // The line is coloured up to the middle of the first day not yet claimed.
    final reached = math.min(claimed, days.length - 1);
    Color lineAt(bool covered) =>
        covered ? AppColors.sage300.fixedLight : AppColors.white.fixedLight;

    return IllustratedCard(
      art: art,
      color: AppColors.sage50.fixedLight,
      borderColor: AppColors.sage300.fixedLight,
      padding: const EdgeInsets.symmetric(
        horizontal: _insetX,
        vertical: _insetY,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: giftSlot,
                child: Center(
                  child: Icon(
                    AppIcons.gift,
                    size: giftSize,
                    color: colors.iconSecondaryAccent,
                  ),
                ),
              ),
              const SizedBox(width: _giftGap),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.s1.copyWith(
                      color: colors.textSecondaryAccent,
                    ),
                  ),
                ),
              ),
              if (days.isNotEmpty) ...[
                const SizedBox(width: _badgeGap),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.sage300.fixedLight,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadii.xxl),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: badgeHeight),
                    child: Padding(
                      padding: _badgePadding,
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          badgeLabel(week),
                          maxLines: 1,
                          softWrap: false,
                          style: AppTypography.buttonTiny.copyWith(
                            color: colors.textPrimaryWhite,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: _rowGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: PlayHubRewardDay(
                      key: ValueKey('play-hub-reward-${days[i].day}'),
                      day: days[i].day,
                      look: lookOf(days[i]),
                      lineBefore: i == 0 ? null : lineAt(i <= reached),
                      lineAfter: i == days.length - 1
                          ? null
                          : lineAt(i < reached),
                      semanticLabel: semanticLabelOf(days[i]),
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
