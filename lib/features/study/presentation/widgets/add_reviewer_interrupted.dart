import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';

/// "Couldn't import the file" (v2 CS12): the state of Add reviewer (86) after
/// an upload broke off.
///
/// A status page under the "Add reviewer" bar: a Talon card ("IMPORT
/// INTERRUPTED", "Couldn't import the file", "Your original file is
/// unchanged. Try again or pick another file.", the warning triangle), one
/// row per failed file ("IMG_2042.jpg" over "Upload interrupted"), 10 apart,
/// and "Try again" pinned at the bottom. [onTryAgain] uploads the files
/// again, [onBack] returns to the page; both lead back to 86, as the
/// prototype does.
///
/// CS12 draws one file. With more, the title and body speak of files
/// (provisional, GAP-54).
class AddReviewerInterrupted extends StatelessWidget {
  const AddReviewerInterrupted({
    super.key,
    required this.fileNames,
    required this.onTryAgain,
    required this.onBack,
  });

  /// The files whose upload broke off, in the order they were added.
  final List<String> fileNames;
  final VoidCallback onTryAgain;
  final VoidCallback onBack;

  static const title = 'Add reviewer';
  static const eyebrow = 'IMPORT INTERRUPTED';
  static const heading = "Couldn't import the file";
  static const body =
      'Your original file is unchanged. Try again or pick another file.';
  static const fileCaption = 'Upload interrupted';
  static const tryAgainLabel = 'Try again';

  /// Provisional copy for more than one failed file (GAP-54).
  static const headingMany = "Couldn't import the files";
  static const bodyMany =
      'Your original files are unchanged. Try again or pick other files.';

  @override
  Widget build(BuildContext context) {
    final many = fileNames.length > 1;
    return StatusScaffold(
      title: title,
      onBack: onBack,
      card: AppStatusCard(
        eyebrow: eyebrow,
        title: many ? headingMany : heading,
        body: many ? bodyMany : body,
        icon: AppIcons.triangleAlert,
        tone: AppStatusTone.talon,
      ),
      primaryLabel: tryAgainLabel,
      onPrimary: onTryAgain,
      children: [
        for (final name in fileNames)
          AppInfoRow(title: name, caption: fileCaption),
      ],
    );
  }
}
