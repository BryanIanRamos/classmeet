import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/offline_pack.dart';
import '../../../home/presentation/widgets/home_meta_line.dart';
import 'materials_format.dart';

/// The card under "Downloaded for offline" (frame 92, "Frame 1168"): the
/// "Ready to study anywhere" header with how much is saved, a divider, the
/// first two [packs] and a "Manage downloads" link.
///
/// 394×263 on the 428 frame with two packs: Grey-50 fill, Grey-300 border,
/// radius 16, padding 4. The header row is 85 tall (padding 16, 40 icon tile,
/// divider under it), each pack row 68 and the link row 32. The header, the
/// chevron and the link open Downloads ([onOpen]); the pack rows are static.
///
/// [usedBytes] is the storage the downloads use, shown after the number of
/// packs ("3 items saved · 120 MB"); without it only the count shows.
///
/// The design lists single files here ("Data Structures Reviewer", "PDF · 12
/// MB"); the data has packs, as frame 90 lists them, so a row shows the pack's
/// title and "Reviewers + 3 quizzes · 48 MB", behind the library icon 90 uses
/// for packs.
class MaterialsOfflineCard extends StatelessWidget {
  const MaterialsOfflineCard({
    super.key,
    required this.packs,
    this.usedBytes,
    required this.onOpen,
  });

  final List<OfflinePack> packs;
  final int? usedBytes;

  /// Opens Downloads (frame 90).
  final VoidCallback onOpen;

  /// How many packs the card lists (spec 92 shows two).
  static const visiblePacks = 2;

  /// Size of the tile around the header icon (spec 92: 40, radius 8).
  static const iconTile = 40.0;

  /// Size of the header icon and of the chevron beside it.
  static const iconSize = 24.0;

  /// Size of the icons in the pack rows and the link (spec 92: 16).
  static const smallIconSize = 16.0;

  /// Gap between the header's icon tile and its text (spec 92: gap 10).
  static const _tileGap = 10.0;

  /// Gap between a pack's check mark and its text (spec 92: gap 10).
  static const _checkGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final used = usedBytes;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            onTap: onOpen,
            parts: [
              TextSpan(text: '${countNoun(packs.length, 'item')} saved'),
              if (used != null) TextSpan(text: sizeLabel(used)),
            ],
          ),
          for (final pack in packs.take(visiblePacks)) _PackRow(pack: pack),
          _ManageLink(onTap: onOpen),
        ],
      ),
    );
  }
}

/// "Ready to study anywhere": the icon tile, the title, the meta line and a
/// chevron, over a Grey-300 divider (the divider is laid out inside the row).
class _Header extends StatelessWidget {
  const _Header({required this.onTap, required this.parts});

  final VoidCallback onTap;
  final List<TextSpan> parts;

  /// Smallest gap between the text and the chevron (spec 92 has 34; the text
  /// takes the room that is left).
  static const _chevronGap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.grey300)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        color: AppColors.plume100,
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadii.xs),
                        ),
                      ),
                      child: SizedBox.square(
                        dimension: MaterialsOfflineCard.iconTile,
                        child: Center(
                          child: Icon(
                            AppIcons.wifiOff,
                            size: MaterialsOfflineCard.iconSize,
                            color: colors.iconAccent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: MaterialsOfflineCard._tileGap),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Fixed copy, so it wraps on the narrowest phones
                          // instead of losing its end to an ellipsis.
                          Text(
                            'Ready to study anywhere',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.s1.copyWith(
                              color: AppColors.grey900,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xxs,
                            ),
                            child: HomeMetaLine(parts: parts),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _chevronGap),
              Icon(
                AppIcons.chevronRight,
                size: MaterialsOfflineCard.iconSize,
                color: colors.iconAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One saved pack: the library icon, the title (B2, Plume-500), "Reviewers + 3
/// quizzes · 48 MB" and a check mark.
class _PackRow extends StatelessWidget {
  const _PackRow({required this.pack});

  final OfflinePack pack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(
            AppIcons.libraryBig,
            size: MaterialsOfflineCard.smallIconSize,
            color: colors.iconAccent,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pack.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.b2.copyWith(color: colors.textAccent),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  HomeMetaLine(
                    parts: [
                      TextSpan(text: pack.contentsLabel),
                      TextSpan(text: sizeLabel(pack.sizeBytes)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: MaterialsOfflineCard._checkGap),
          Icon(
            AppIcons.circleCheck,
            size: MaterialsOfflineCard.smallIconSize,
            color: colors.iconSecondaryAccent,
          ),
        ],
      ),
    );
  }
}

/// "Manage downloads >" in Sage-500 (C3 Medium), 32 tall.
class _ManageLink extends StatelessWidget {
  const _ManageLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'Manage downloads',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c3Medium.copyWith(
                      color: colors.textSecondaryAccent,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Icon(
                  AppIcons.chevronRight,
                  size: MaterialsOfflineCard.smallIconSize,
                  color: colors.iconSecondaryAccent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
