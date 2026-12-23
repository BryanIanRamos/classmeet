import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/display/app_list_row.dart';
import '../../../../core/widgets/layout/app_sheet.dart';

/// What the "more" button of a section in the reviewer editor offers
/// (D-41).
enum ReviewerSectionAction {
  moveUp('Move up', AppIcons.arrowUp),
  moveDown('Move down', AppIcons.arrowDown),
  remove('Remove section', AppIcons.trash2);

  const ReviewerSectionAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Opens the actions of section [number] and returns the one picked, or
/// null when the sheet is closed. Moving is offered only where the section
/// can go.
Future<ReviewerSectionAction?> showReviewerSectionActions(
  BuildContext context, {
  required int number,
  required bool canMoveUp,
  required bool canMoveDown,
}) => showAppSheet<ReviewerSectionAction>(
  context,
  builder: (_) => ReviewerSectionActionsSheet(
    number: number,
    canMoveUp: canMoveUp,
    canMoveDown: canMoveDown,
  ),
);

/// The sheet of a section's actions (D-41; no frame, INC-114): an
/// [AppSheet] titled "Section 2" with a close button, and a plain
/// [AppListRow] per action (glyph, label), as the quiz builder's.
class ReviewerSectionActionsSheet extends StatelessWidget {
  const ReviewerSectionActionsSheet({
    super.key,
    required this.number,
    required this.canMoveUp,
    required this.canMoveDown,
  });

  final int number;
  final bool canMoveUp;
  final bool canMoveDown;

  @override
  Widget build(BuildContext context) {
    final actions = [
      if (canMoveUp) ReviewerSectionAction.moveUp,
      if (canMoveDown) ReviewerSectionAction.moveDown,
      ReviewerSectionAction.remove,
    ];
    return AppSheet(
      title: 'Section $number',
      onClose: () => Navigator.pop(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final action in actions)
            AppListRow(
              key: ValueKey(action),
              style: AppListRowStyle.plain,
              leadingIcon: action.icon,
              title: action.label,
              onTap: () => Navigator.pop(context, action),
            ),
        ],
      ),
    );
  }
}
