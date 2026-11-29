import 'package:flutter/material.dart';

import '../../../../core/format/count_noun.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/add_reviewer_controller.dart';
import 'add_reviewer_upload_row.dart';

/// "Uploads" with its file count and the upload rows (frame 86): the S1
/// title and a B3 grey "1 file" in a 28 high row, 8 above the rows, which are
/// 16 apart.
///
/// The count is the files that are done and go into the reviewer: the design
/// reads "1 file" with one finished and one still going up. [onRemove] is the
/// trash (a finished file) and the ✕ (a file going up or failed); [onRetry]
/// restarts a failed one.
class AddReviewerUploadsSection extends StatelessWidget {
  const AddReviewerUploadsSection({
    super.key,
    required this.uploads,
    required this.onRemove,
    required this.onRetry,
  });

  /// Height of the title row.
  static const headerHeight = 28.0;

  final List<UploadEntry> uploads;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = uploads.where((u) => u.isDone).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: headerHeight,
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Uploads',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.s1.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                countNoun(done, 'file'),
                key: const ValueKey('uploads-count'),
                style: AppTypography.b3.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var i = 0; i < uploads.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          AddReviewerUploadRow(
            key: ValueKey('upload-${uploads[i].id}'),
            entry: uploads[i],
            onRemove: () => onRemove(uploads[i].id),
            onRetry: () => onRetry(uploads[i].id),
          ),
        ],
      ],
    );
  }
}
