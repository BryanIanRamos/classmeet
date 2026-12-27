import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_images.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/illustrated_card.dart';

/// The balance card of Talon credits (frame 14, "Frame 1191"): the talon
/// balance over a divider, then where to get more ("Need more Talons?", "Get
/// more Talons") and "View Talon history".
///
/// Talons are paid only (D-33), so the design's "Your next reward" block
/// (free talons at 171/300, its chip, bar and encouragement) became a short
/// line about packs and Premium with a link to the wallet, in the same
/// colours and padding; "View rewards history" became "View Talon history".
///
/// Talon-100 fill, Talon-700 border, radius 16, 396×283 (Figma: a 394×281
/// box with its 1 dp stroke outside). The two inner frames sit 16 inside that
/// box, so 17 from the card's edge, 362 wide: the balance row (115, with a
/// 1 dp bottom divider that is part of its height) and the next-reward block
/// (130 in the design; shorter now); the box ends 20 after them. The card art
/// (Ollie on the coins, `home_talon_balance`, with the cloud glows) arrives
/// with the manual exports (1.8): pass it as [art]; until then the card is
/// plain Talon-100.
class TalonBalanceCard extends StatelessWidget {
  const TalonBalanceCard({
    super.key,
    required this.talons,
    required this.onGetMore,
    required this.onViewHistory,
    this.art,
  });

  final int talons;

  /// "Get more Talons": the wallet's packs and Premium.
  final VoidCallback onGetMore;

  /// "View Talon history".
  final VoidCallback onViewHistory;

  static const needMoreTitle = 'Need more Talons?';
  static const needMoreLine = 'Buy a pack, or go Premium for unlimited AI.';
  static const getMoreLabel = 'Get more Talons';
  static const historyLabel = 'View Talon history';

  /// Text-free card art (manual export 1.8); null shows the plain fill.
  final AppImage? art;

  /// The inner frames start 16 inside the box. [IllustratedCard] draws its
  /// border over the edge without taking layout space, so the 1 dp stroke
  /// that sits outside the Figma box is added to the padding.
  static const _inset = IllustratedCard.borderWidth + AppSpacing.md;

  /// The box ends 20 after the get-more block.
  static const _bottomInset = IllustratedCard.borderWidth + AppSpacing.lg;

  static const _padding = EdgeInsets.fromLTRB(
    _inset,
    _inset,
    _inset,
    _bottomInset,
  );

  /// Stroke between the balance and the next reward (Figma stroke 1).
  static const _dividerHeight = 1.0;

  /// Key of the divider, for tests.
  static const dividerKey = ValueKey('talon-balance-divider');

  /// The links are 16 tall in the design; 16 of padding above and below make
  /// each tap target 48 tall (13.3). The gap above and the block's bottom
  /// padding give up the same 16, so the text sits where the design has it.
  static const _linkPadding = AppSpacing.md;

  /// Between the two links when they share a line.
  static const _linkGap = AppSpacing.md;

  static const _chevronSize = 16.0;

  @override
  Widget build(BuildContext context) {
    return IllustratedCard(
      art: art,
      color: AppColors.talon100.fixedLight,
      borderColor: AppColors.talon700.fixedLight,
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Balance(talons: talons),
          SizedBox(
            key: dividerKey,
            height: _dividerHeight,
            child: ColoredBox(color: AppColors.talon700.fixedLight),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md - _linkPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _GetMore(),
                const SizedBox(height: AppSpacing.md - _linkPadding),
                // Side by side when they fit, else one under the other.
                Wrap(
                  spacing: _linkGap,
                  children: [
                    _Link(label: getMoreLabel, onTap: onGetMore),
                    _Link(label: historyLabel, onTap: onViewHistory),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "YOUR TALON BALANCE", the number and its unit (spec 14, "Frame 1134":
/// 82 tall, 4 between the lines, 16 around it).
class _Balance extends StatelessWidget {
  const _Balance({required this.talons});

  final int talons;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR TALON BALANCE',
            style: AppTypography.b3.copyWith(
              color: AppColors.talon700.fixedLight,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '$talons',
            style: AppTypography.h3.copyWith(
              color: AppColors.talon900.fixedLight,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            nounFor(talons, 'talon'),
            style: AppTypography.c1.copyWith(
              color: AppColors.talon700.fixedLight,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Need more Talons?" and where they come from, in the design's "Your next
/// reward" colours: B3 Talon-900 over C1 Talon-700, 4 apart.
class _GetMore extends StatelessWidget {
  const _GetMore();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          TalonBalanceCard.needMoreTitle,
          style: AppTypography.b3.copyWith(
            color: AppColors.talon900.fixedLight,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          TalonBalanceCard.needMoreLine,
          style: AppTypography.c1.copyWith(
            color: AppColors.talon700.fixedLight,
          ),
        ),
      ],
    );
  }
}

/// A link with a chevron, "Get more Talons ›" or "View Talon history ›"
/// (spec 14, "Frame 1156": 16 tall, 4 between the text and the 16 chevron).
class _Link extends StatelessWidget {
  const _Link({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: TalonBalanceCard._linkPadding,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.c2.copyWith(
                    color: AppColors.talon900.fixedLight,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Icon(
                AppIcons.chevronRight,
                size: TalonBalanceCard._chevronSize,
                color: AppColors.talon900.fixedLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
