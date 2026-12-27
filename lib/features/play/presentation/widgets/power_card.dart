import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/power_cards.dart';
import 'power_card_art.dart';

/// The colours of a [PowerCardTone] (D-47): a pastel [fill] with dark text,
/// or, for [PowerCardTone.night] (an enemy's spell), grey-900 with white.
extension PowerCardToneColors on PowerCardTone {
  Color get fill => switch (this) {
    PowerCardTone.sky => AppColors.sky100,
    PowerCardTone.sage => AppColors.sage100,
    PowerCardTone.talon => AppColors.talon100,
    PowerCardTone.sprout => AppColors.sprout100,
    PowerCardTone.ember => AppColors.ember100,
    PowerCardTone.plume => AppColors.plume100,
    PowerCardTone.grey => AppColors.grey200,
    PowerCardTone.night => AppColors.grey900,
  };

  /// The kicker, the glyph and the confetti.
  Color get ink => switch (this) {
    PowerCardTone.sky => AppColors.sky700,
    PowerCardTone.sage => AppColors.sage700,
    PowerCardTone.talon => AppColors.talon700,
    PowerCardTone.sprout => AppColors.sprout700,
    PowerCardTone.ember => AppColors.ember700,
    PowerCardTone.plume => AppColors.plume500,
    PowerCardTone.grey => AppColors.grey600,
    PowerCardTone.night => AppColors.talon300,
  };

  /// The circle behind the art.
  Color get halo => switch (this) {
    PowerCardTone.sky => AppColors.sky50,
    PowerCardTone.sage => AppColors.sage50,
    PowerCardTone.talon => AppColors.talon50,
    PowerCardTone.sprout => AppColors.sprout50,
    PowerCardTone.ember => AppColors.ember50,
    PowerCardTone.plume => AppColors.plume50,
    PowerCardTone.grey => AppColors.grey100,
    PowerCardTone.night => AppColors.white10,
  };

  /// The name and the line.
  Color get text =>
      this == PowerCardTone.night ? AppColors.onFill : AppColors.grey900;
}

/// How big a [PowerCardView] is drawn. Its width comes from its parent.
enum PowerCardSize {
  /// The pop-up's card: kicker, art, name and what it does.
  large(
    border: 4,
    radius: AppRadii.xl,
    padding: AppSpacing.md,
    kicker: AppTypography.c1Bold,
    title: AppTypography.h5,
    line: AppTypography.b3,
    showsLine: true,
  ),

  /// A card in a row that tells all of it (the Boss Fight camp's choice):
  /// kicker, art, name and what it does, in small type.
  medium(
    border: 3,
    radius: AppRadii.md,
    padding: AppSpacing.xs,
    kicker: AppTypography.c3Bold,
    title: AppTypography.b3Bold,
    line: AppTypography.c1,
    showsLine: true,
  ),

  /// A card in a row (a 1v1 stop's offers): art and name.
  small(
    border: 3,
    radius: AppRadii.sm,
    padding: AppSpacing.xs,
    kicker: AppTypography.c3Bold,
    title: AppTypography.c1Bold,
    line: AppTypography.c1,
    showsLine: false,
  );

  const PowerCardSize({
    required this.border,
    required this.radius,
    required this.padding,
    required this.kicker,
    required this.title,
    required this.line,
    required this.showsLine,
  });

  /// The white edge, like a printed card's.
  final double border;
  final double radius;
  final double padding;
  final TextStyle kicker;
  final TextStyle title;
  final TextStyle line;

  /// Shows the kicker and what the card does.
  final bool showsLine;
}

/// A power-up as a portrait card (D-47; no Figma frame, INC-119): a pastel
/// card with a white edge, its art on top, then its name in large type and
/// what it does. [footer] goes under it (a price, "In hand"). [selected]
/// rings it in Sage; [onTap] makes it a button.
class PowerCardView extends StatelessWidget {
  const PowerCardView({
    super.key,
    required this.card,
    this.size = PowerCardSize.large,
    this.footer,
    this.selected = false,
    this.onTap,
  });

  final PowerCard card;
  final PowerCardSize size;
  final Widget? footer;
  final bool selected;
  final VoidCallback? onTap;

  static const selectedRing = 3.0;

  @override
  Widget build(BuildContext context) {
    final tone = card.tone;
    final kicker = card.kicker;
    final face = DecoratedBox(
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(size.radius),
        border: Border.all(color: AppColors.white, width: size.border),
        boxShadow: AppShadows.s300,
      ),
      child: Padding(
        padding: EdgeInsets.all(size.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (size.showsLine && kicker != null) ...[
              Text(
                kicker,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: size.kicker.copyWith(color: tone.ink),
              ),
              SizedBox(
                height: size == PowerCardSize.large
                    ? AppSpacing.xs
                    : AppSpacing.xxs,
              ),
            ],
            AspectRatio(
              aspectRatio: 1,
              child: PowerCardArt(
                art: card.art,
                tone: tone,
                theirs: card.theirs,
                caster: card.caster,
              ),
            ),
            SizedBox(
              height: size == PowerCardSize.large
                  ? AppSpacing.sm
                  : AppSpacing.xxs,
            ),
            Text(
              card.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: size.title.copyWith(color: tone.text),
            ),
            if (size.showsLine) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                card.line,
                textAlign: TextAlign.center,
                style: size.line.copyWith(color: tone.text),
              ),
            ],
            if (footer case final footer?) ...[
              SizedBox(height: size.padding),
              footer,
            ],
          ],
        ),
      ),
    );
    final ringed = selected
        ? DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size.radius),
              border: Border.all(color: AppColors.sage500, width: selectedRing),
            ),
            child: face,
          )
        : face;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '${kicker == null ? '' : '$kicker. '}${card.title}. ${card.line}',
      excludeSemantics: true,
      child: onTap == null
          ? ringed
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: ringed,
            ),
    );
  }
}

/// A power-up as a short strip (D-47): its art, kicker and name, and what it
/// does on one line. The small pop-up that slides in once a card has been
/// seen in full; a tap opens it in full.
class PowerCardStrip extends StatelessWidget {
  const PowerCardStrip({super.key, required this.card, this.onTap});

  final PowerCard card;
  final VoidCallback? onTap;

  static const artSize = 56.0;
  static const border = 3.0;

  @override
  Widget build(BuildContext context) {
    final tone = card.tone;
    final kicker = card.kicker;
    return Semantics(
      button: onTap != null,
      liveRegion: true,
      label: '${kicker == null ? '' : '$kicker. '}${card.title}. ${card.line}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tone.fill,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.white, width: border),
            boxShadow: AppShadows.s300,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: artSize,
                  child: PowerCardArt(art: card.art, tone: tone, solo: true),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (kicker != null)
                        Text(
                          kicker,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.c1Bold.copyWith(color: tone.ink),
                        ),
                      Text(
                        card.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.s2.copyWith(color: tone.text),
                      ),
                      Text(
                        card.line,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c1.copyWith(color: tone.text),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
