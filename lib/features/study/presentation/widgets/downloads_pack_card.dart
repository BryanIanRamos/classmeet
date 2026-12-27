import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/offline_pack.dart';
import 'classes_row.dart' show ClassTone;
import 'materials_format.dart';

/// "Reviewers + 3 quizzes · 48 MB": what a pack holds and how big it is.
String downloadsPackMeta(OfflinePack pack) =>
    '${pack.contentsLabel} · ${sizeLabel(pack.sizeBytes)}';

/// The tint of the pack at [index] in the list. Frame 90 shows its three packs
/// in Sage, Plume and Sky, in that order, with no rule behind it, so the tones
/// follow the position and repeat.
ClassTone downloadsToneAt(int index) => _tones[index % _tones.length];

const _tones = [ClassTone.sage, ClassTone.plume, ClassTone.sky];

/// A pack's icon tile with its title and contents (frame 90, "Frame 1155"): a
/// 40 square tile (radius 8) with the library icon in the [tone]'s colours, 10
/// apart from the title (S1, black) over [downloadsPackMeta] (C3, Grey-400),
/// 4 apart.
///
/// The title takes two lines before it is cut, so a long pack name can still be
/// read in full on a narrow phone; the design shows one line. With [readable]
/// the contents line is C1 in Grey-500 instead (the remove sheet, where the
/// light C3 of the list would be hard to read).
class DownloadsPackInfo extends StatelessWidget {
  const DownloadsPackInfo({
    super.key,
    required this.pack,
    required this.tone,
    this.readable = false,
  });

  final OfflinePack pack;
  final ClassTone tone;
  final bool readable;

  /// Side of the icon tile (spec 90, "Button" 40×40) and size of its icon.
  static const tileSize = 40.0;
  static const iconSize = 24.0;

  /// Gap between the tile and the text (spec 90: gap 10).
  static const tileGap = 10.0;

  /// Gap between the title and the contents (spec 90: gap 4).
  static const lineGap = AppSpacing.xxs;

  /// Lines the title and the contents may take before they are cut.
  static const maxLines = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: tileSize,
          height: tileSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tone.tile,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.xs)),
          ),
          child: Icon(AppIcons.libraryBig, size: iconSize, color: tone.glyph),
        ),
        const SizedBox(width: tileGap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pack.title,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.s1.copyWith(color: AppColors.grey900),
              ),
              const SizedBox(height: lineGap),
              Text(
                downloadsPackMeta(pack),
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: readable
                    ? AppTypography.c1.copyWith(color: colors.textSecondary)
                    : AppTypography.c3.copyWith(color: colors.textGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One downloaded pack in the list of Downloads (frame 90, "Frame 1237"): the
/// Home list card (Grey-50, Grey-300 border, radius 16, padding 16, 80 high
/// with a one-line title) holding a [DownloadsPackInfo] and a Grey-400 chevron.
/// A tap calls [onTap].
///
/// The design has a chevron and no detail screen, so a tap opens the remove
/// sheet (provisional). The card is one button for screen readers, named by the
/// pack's title and contents.
class DownloadsPackCard extends StatelessWidget {
  const DownloadsPackCard({
    super.key,
    required this.pack,
    required this.tone,
    required this.onTap,
  });

  final OfflinePack pack;
  final ClassTone tone;
  final VoidCallback onTap;

  /// Side of the chevron's slot (spec 90, "Button" 40×40) and size of the icon.
  static const slot = 40.0;
  static const iconSize = 24.0;

  /// Smallest gap before the chevron (spec 90: gap 16).
  static const chevronGap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      semanticLabel: '${pack.title}, ${downloadsPackMeta(pack)}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Expanded(
              child: DownloadsPackInfo(pack: pack, tone: tone),
            ),
            const SizedBox(width: chevronGap),
            SizedBox.square(
              dimension: slot,
              child: Center(
                child: Icon(
                  AppIcons.chevronRight,
                  size: iconSize,
                  color: context.colors.iconGrey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
