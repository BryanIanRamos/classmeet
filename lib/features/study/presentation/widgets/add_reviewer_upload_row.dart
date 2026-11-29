import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_progress_bar.dart';
import '../../../../data/models/material.dart';
import '../../application/add_reviewer_controller.dart';

/// "2MB / 2MB": the bytes of [item] sent over its total, in MB; in KB (or
/// bytes) when the file is under 1 MB. One decimal at most, none when whole.
String uploadSizeLabel(UploadItem item) {
  final (unit, suffix) = switch (item.totalBytes) {
    >= _megabyte => (_megabyte, 'MB'),
    >= _kilobyte => (_kilobyte, 'KB'),
    _ => (1, 'B'),
  };
  String amount(int bytes) {
    final value = (bytes / unit).toStringAsFixed(1);
    return value.endsWith('.0') ? value.substring(0, value.length - 2) : value;
  }

  return '${amount(item.sentBytes)}$suffix / ${amount(item.totalBytes)}$suffix';
}

const _kilobyte = 1024;
const _megabyte = 1024 * 1024;

/// The icon of an upload row: an image for photos, a document for the rest.
IconData uploadIconFor(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final extension = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  return switch (extension) {
    'jpg' || 'jpeg' || 'png' || 'heic' || 'webp' => AppIcons.fileImage,
    _ => AppIcons.fileText,
  };
}

/// One file in "Uploads" (frame 86): the file icon, its name, "sent / total",
/// and, at the top right, a trash for a finished file or a ✕ for one going up
/// (cancels it) or one that failed (drops it).
///
/// A file going up also shows a progress bar with its percentage (8 tall, the
/// label 4 away, in a 22 band) under the name; the design snaps it to fifths,
/// here it follows the bytes. A failed upload (provisional, not designed) says
/// "Upload failed" in the error colour with a "Retry" next to it. The card is
/// the screen's list card (Grey-50, Grey-300 outline, radius 16, padding 16).
class AddReviewerUploadRow extends StatelessWidget {
  const AddReviewerUploadRow({
    super.key,
    required this.entry,
    required this.onRemove,
    required this.onRetry,
  });

  /// The file icon sits in a 39 x 32 slot (the design's icon "button").
  static const leadingWidth = 39.0;
  static const leadingHeight = 32.0;
  static const iconSize = 24.0;
  static const leadingGap = 10.0;

  /// The trash and ✕ icons are 16; they sit at the top right of a larger
  /// tap target.
  static const actionIconSize = 16.0;
  static const actionTarget = 40.0;

  final UploadEntry entry;

  /// Trash, ✕ (cancel on a file going up, remove on a failed one).
  final VoidCallback onRemove;

  /// "Retry" on a failed file.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: leadingWidth,
                height: leadingHeight,
                child: Center(
                  child: Icon(
                    uploadIconFor(entry.fileName),
                    size: iconSize,
                    color: colors.iconSecondaryAccent,
                  ),
                ),
              ),
              const SizedBox(width: leadingGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.s1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    _caption(colors),
                  ],
                ),
              ),
              _action(colors),
            ],
          ),
          if (entry.isUploading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: AppProgressBar(
                value: entry.item.fraction,
                label: '${(entry.item.fraction * 100).round()}%',
                flatFill: true,
                semanticLabel: 'Uploading ${entry.fileName}',
              ),
            ),
        ],
      ),
    );
  }

  /// "2MB / 2MB" (C1, 4 above and below), or the failure with its retry.
  Widget _caption(AppSemanticColors colors) {
    if (!entry.failed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
        child: Text(
          uploadSizeLabel(entry.item),
          style: AppTypography.c1.copyWith(color: colors.textSecondary),
        ),
      );
    }
    return Row(
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Text(
              'Upload failed',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(color: AppColors.ember500),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Retry upload of ${entry.fileName}',
          excludeSemantics: true,
          child: GestureDetector(
            key: const ValueKey('upload-retry'),
            behavior: HitTestBehavior.opaque,
            onTap: onRetry,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xxs,
              ),
              child: Text(
                'Retry',
                style: AppTypography.c2.copyWith(
                  color: colors.textSecondaryAccent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The trash of a finished file, or the ✕ of one going up or failed.
  Widget _action(AppSemanticColors colors) {
    final done = entry.isDone;
    return Semantics(
      button: true,
      label: entry.isUploading
          ? 'Cancel upload of ${entry.fileName}'
          : 'Remove ${entry.fileName}',
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('upload-action'),
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: SizedBox(
          width: actionTarget,
          height: actionTarget,
          child: Align(
            alignment: Alignment.topRight,
            child: Icon(
              done ? AppIcons.trash2 : AppIcons.x,
              size: actionIconSize,
              color: colors.iconBlack,
            ),
          ),
        ),
      ),
    );
  }
}
