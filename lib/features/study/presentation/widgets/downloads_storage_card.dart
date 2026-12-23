import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/offline_pack.dart';
import 'materials_format.dart';

/// "Storage used" (frame 90, "Frame 1228"): the Home list card (Grey-50,
/// Grey-300 border, radius 16, padding 16) with "Storage used" (S1) and
/// "120 MB / 500 MB" (C1, Grey-500) on one row, over an 8 high bar.
///
/// The bar follows the data: the share of [usage] that is used, drawn as one
/// Sage-500 fill on a Grey-200 track with a square end (24 % for 120 of 500
/// MB). The design draws two of five segments (about 37 %) whatever the
/// numbers; a fixed bar would not say anything.
///
/// For screen readers the card is the bar: "Storage used", with the value
/// "120 MB of 500 MB used" (the texts around it say the same).
class DownloadsStorageCard extends StatelessWidget {
  const DownloadsStorageCard({super.key, required this.usage});

  final StorageUsage usage;

  static const title = 'Storage used';

  /// Space above and below the bar (spec 90, "Frame 1232": padding 4/0 around
  /// the 8 high bar).
  static const barPadding = AppSpacing.xxs;

  /// Smallest gap between the title and the amount.
  static const amountGap = AppSpacing.md;

  /// "120 MB / 500 MB".
  static String amountLabel(StorageUsage usage) =>
      '${sizeLabel(usage.usedBytes)} / ${sizeLabel(usage.totalBytes)}';

  /// "120 MB of 500 MB used", the value a screen reader says for the bar.
  static String valueLabel(StorageUsage usage) =>
      '${sizeLabel(usage.usedBytes)} of ${sizeLabel(usage.totalBytes)} used';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.s1.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(width: amountGap),
                Text(
                  amountLabel(usage),
                  maxLines: 1,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: barPadding),
            child: Semantics(
              label: title,
              value: valueLabel(usage),
              excludeSemantics: true,
              child: AppProgressBar(value: usage.fraction, flatFill: true),
            ),
          ),
        ],
      ),
    );
  }
}
