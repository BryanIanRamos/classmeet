import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// Where the reviewer editor's "Add photo" takes a photo from (D-42).
enum ReviewerPhotoSource {
  camera('Take photo', AppIcons.camera),
  gallery('Choose from gallery', AppIcons.images);

  const ReviewerPhotoSource(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Asks where a photo comes from; null when the sheet is closed.
Future<ReviewerPhotoSource?> showReviewerPhotoSources(BuildContext context) =>
    showAppSheet<ReviewerPhotoSource>(
      context,
      builder: (_) => const ReviewerPhotoSourceSheet(),
    );

/// The "Add photo" sheet (D-42; no frame, INC-115): an [AppSheet] titled
/// "Add photo" with a plain [AppListRow] per source, as the section
/// actions sheet.
class ReviewerPhotoSourceSheet extends StatelessWidget {
  const ReviewerPhotoSourceSheet({super.key});

  static const title = 'Add photo';

  @override
  Widget build(BuildContext context) => AppSheet(
    title: title,
    onClose: () => Navigator.pop(context),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final source in ReviewerPhotoSource.values)
          AppListRow(
            key: ValueKey(source),
            style: AppListRowStyle.plain,
            leadingIcon: source.icon,
            title: source.label,
            onTap: () => Navigator.pop(context, source),
          ),
      ],
    ),
  );
}
