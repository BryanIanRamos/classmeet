import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';

/// How a day of the login rewards looks (frame 122, the seven "Day n"
/// circles).
enum PlayHubRewardLook {
  /// A claimed day: a Sage-500 circle with a check, and a Sage-500 pill.
  claimed(
    AppColors.sage500,
    AppIcons.check,
    AppColors.plume50,
    AppColors.sage50,
  ),

  /// A day still to come: a white circle with a Sage-300 gift, and a white
  /// pill.
  upcoming(
    AppColors.white,
    AppIcons.gift,
    AppColors.sage300,
    AppColors.sage300,
  ),

  /// The big reward at the end of the week: Talon-300 with a Talon-700 gift.
  grand(
    AppColors.talon300,
    AppIcons.gift,
    AppColors.talon700,
    AppColors.talon700,
  );

  const PlayHubRewardLook(
    this.fill,
    this.icon,
    this.iconColor,
    this.labelColor,
  );

  /// Fill of the circle and of the pill under it.
  final Color fill;
  final IconData icon;
  final Color iconColor;

  /// The colour of "Day n" on the pill.
  final Color labelColor;
}

/// One day of the login rewards strip (frame 122, "Frame 1313" to "Frame
/// 1319"): a 40 circle with a 16 icon, a 2 gap and a 40×14 pill with "Day n".
///
/// The cell is as wide as the slot it is given (the strip shares its width
/// between the days) and centres the circle and the pill in it. Behind the
/// circle runs the strip's connecting line, 1 thick and 1.5 below the circle's
/// middle (spec "Group 68": y 22 of a 56 tall strip): [lineBefore] fills the
/// half cell to the left of the circle's middle and [lineAfter] the half to
/// the right; null draws nothing there (the ends of the strip). The circle
/// covers the line, so it shows in the gaps between circles.
///
/// The pill's text is C3 Bold (10/14): the design sets it at 6/14 Bold
/// (INC-7), which the type scale has no step for. It shrinks to fit the pill
/// at large text sizes and the pill grows with the line.
class PlayHubRewardDay extends StatelessWidget {
  const PlayHubRewardDay({
    super.key,
    required this.day,
    required this.look,
    this.lineBefore,
    this.lineAfter,
    this.semanticLabel,
  });

  /// The day number, 1 to 7: the pill says "Day $day".
  final int day;
  final PlayHubRewardLook look;

  /// Colour of the line left of the circle's middle; null for none.
  final Color? lineBefore;

  /// Colour of the line right of the circle's middle; null for none.
  final Color? lineAfter;

  /// What a screen reader says for the day; defaults to the pill's text.
  final String? semanticLabel;

  /// Diameter of the circle, and the width of the pill under it.
  static const circle = 40.0;

  static const iconSize = 16.0;

  /// Space between the circle and the pill (spec: gap 2).
  static const labelGap = 2.0;

  /// Height of the pill: the C3 line (spec: 14).
  static const pillHeight = 14.0;

  /// Space at each side of the pill's text (spec: 3).
  static const _pillPadding = 3.0;

  /// The line's distance from the top of the circle and its thickness (spec
  /// "Group 68": a 1 stroke centred 22 down the strip, so it covers 21.5 to
  /// 22.5).
  static const connectorTop = 21.5;
  static const connectorThickness = 1.0;

  /// The text of the pill.
  static String labelFor(int day) => 'Day $day';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? labelFor(day),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            // The whole slot wide, so the line reaches its edges and joins
            // the next day's.
            width: double.infinity,
            height: circle,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: connectorTop,
                  height: connectorThickness,
                  child: Row(
                    // Tight height: an empty box would be 0 tall.
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ColoredBox(
                          color: lineBefore ?? Colors.transparent,
                        ),
                      ),
                      Expanded(
                        child: ColoredBox(
                          color: lineAfter ?? Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: look.fill.fixedLight,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: circle,
                    child: Center(
                      child: Icon(
                        look.icon,
                        size: iconSize,
                        color: look.iconColor.fixedLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: labelGap),
          SizedBox(
            width: circle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: look.fill.fixedLight,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadii.xxl),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: pillHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _pillPadding),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labelFor(day),
                        maxLines: 1,
                        softWrap: false,
                        style: AppTypography.c3Bold.copyWith(
                          color: look.labelColor.fixedLight,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
